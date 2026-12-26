import CoreImage
import DraftKit
import ReplayKit

final class SampleHandler: RPBroadcastSampleHandler {
  private var relay: Relay?
  private let channel = Files.channel, context = CIContext(options: [.cacheIntermediates: false])
  private var ticket: Ticket?, reader: Reader?, sequence = 0, orientation: UInt32 = 1
  private var last = Double.negativeInfinity, stable = Stable()
  override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
    guard let t = channel?.ticket, (0..<180).contains(Date().timeIntervalSince(t.created)) else {
      return fail()
    }
    ticket = t
    if t.output != .off { do { relay = try Relay(t) } catch { return fail() } }
    if !t.marker {
      reader = Files.load()
      if reader == nil { fail() }
    }
  }
  private func fail() {
    relay?.stop()
    relay = nil
    if let t = ticket { channel?.clear(t) }
    ticket = nil
    reader = nil
    finishBroadcastWithError(
      NSError(
        domain: "Slengine", code: 1,
        userInfo: [
          NSLocalizedDescriptionKey:
            "Prepare a fresh session in Draft Lab and check the shared group."
        ]))
  }
  override func broadcastPaused() {
    relay?.pause()
    if let t = ticket {
      sequence += 1
      try? channel?.send(
        Pulse(
          ticket: t, sequence: sequence, marker: nil, orientation: orientation, draft: Draft(),
          paused: true))
    }
  }
  override func broadcastResumed() { last = -.infinity }
  override func broadcastFinished() {
    if let t = ticket { channel?.clear(t) }
    relay?.stop()
    relay = nil
    ticket = nil
    reader = nil
    stable = Stable()
    sequence = 0
    last = -.infinity
    context.clearCaches()
  }
  override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with type: RPSampleBufferType) {
    guard type == .video, let t = ticket, let buffer = CMSampleBufferGetImageBuffer(sampleBuffer)
    else { return }
    let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds
    guard pts.isFinite, pts > last else { return }
    autoreleasepool {
      let time = Date()
      orientation =
        (CMGetAttachment(
          sampleBuffer, key: RPVideoSampleOrientationKey as CFString, attachmentModeOut: nil)
        as? NSNumber)?.uint32Value ?? 1
      let image = CIImage(cvPixelBuffer: buffer).oriented(
        forExifOrientation: Int32(clamping: orientation))
      if pts - last >= (t.marker ? 0.2 : 0.45) {
        guard channel?.ticket?.nonce == t.nonce else {
          relay?.stop()
          relay = nil
          return fail()
        }
      }
      relay?.frame(image, pts: pts)
      guard pts - last >= (t.marker ? 0.2 : 0.45) else { return }
      last = pts
      let marker = t.marker ? Reader.marker(image, context: context) : nil
      if let r = reader { stable.feed(r.scan(image, ocr: sequence % 3 == 0 || sequence % 3 == 1)) }
      guard Date().timeIntervalSince(time) < 1.5 else { return }
      sequence += 1
      relay?.board(stable.draft)
      do {
        try channel?.send(
          Pulse(
            ticket: t, sequence: sequence, marker: marker, orientation: orientation,
            draft: stable.draft, at: time, port: relay?.port, generation: stable.generation))
      } catch { fail() }
    }
  }
}
