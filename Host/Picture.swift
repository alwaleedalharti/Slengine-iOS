import AVKit
import DraftKit
import ReplayKit
import SwiftUI

struct BroadcastButton: UIViewRepresentable {
  func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
    let picker = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 48, height: 48))
    picker.preferredExtension = Bundle.main.object(forInfoDictionaryKey: "BroadcastID") as? String
    picker.showsMicrophoneButton = false
    return picker
  }
  func updateUIView(_ view: RPSystemBroadcastPickerView, context: Context) {}
}

final class Surface: UIView {
  override class var layerClass: AnyClass { AVSampleBufferDisplayLayer.self }
  var video: AVSampleBufferDisplayLayer { layer as! AVSampleBufferDisplayLayer }
}
struct Preview: UIViewRepresentable {
  let picture: Picture
  func makeUIView(context: Context) -> Surface { picture.surface }
  func updateUIView(_ view: Surface, context: Context) {}
}

final class Picture: NSObject, ObservableObject, AVPictureInPictureSampleBufferPlaybackDelegate,
  AVPictureInPictureControllerDelegate
{
  let surface = Surface()
  private var pip: AVPictureInPictureController?, timer: Timer?, counter = 0
  private var paused = false
  @Published var status = "—"
  @Published var active = false
  var lines: () -> [String] = { [] }
  var compact = false, alpha: CGFloat = 1
  override init() {
    super.init()
    surface.video.videoGravity = .resizeAspect
    if AVPictureInPictureController.isPictureInPictureSupported() {
      let source = AVPictureInPictureController.ContentSource(
        sampleBufferDisplayLayer: surface.video, playbackDelegate: self)
      pip = AVPictureInPictureController(contentSource: source)
      pip?.delegate = self
      pip?.requiresLinearPlayback = true
    } else {
      status = "PiP unavailable"
    }
    NotificationCenter.default.addObserver(
      self, selector: #selector(recover), name: UIApplication.didBecomeActiveNotification,
      object: nil)
    NotificationCenter.default.addObserver(
      self, selector: #selector(recover), name: AVAudioSession.interruptionNotification, object: nil
    )
  }
  @objc private func recover() {
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      if self.active { try? AVAudioSession.sharedInstance().setActive(true) }
      self.surface.video.flush()
      self.draw()
    }
  }
  func prepare() {
    guard timer == nil else { return }
    draw()
    timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
      self?.draw()
    }
  }
  func toggle() {
    guard let pip else { return }
    if pip.isPictureInPictureActive {
      pip.stopPictureInPicture()
      return
    }
    do {
      let audio = AVAudioSession.sharedInstance()
      try audio.setCategory(.playback, mode: .moviePlayback, options: [.mixWithOthers])
      try audio.setActive(true)
      paused = false
      draw()
      guard pip.isPictureInPicturePossible else {
        status = "PiP is not ready"
        releaseAudio()
        return
      }
      pip.startPictureInPicture()
    } catch { status = error.localizedDescription }
  }
  private func releaseAudio() {
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }
  func pictureInPictureControllerDidStartPictureInPicture(
    _ controller: AVPictureInPictureController
  ) {
    active = true
    status = "PiP ✓"
  }
  func pictureInPictureControllerDidStopPictureInPicture(_ controller: AVPictureInPictureController)
  {
    active = false
    paused = false
    status = "—"
    releaseAudio()
    surface.video.flush()
  }
  func pictureInPictureController(
    _ controller: AVPictureInPictureController, failedToStartPictureInPictureWithError error: Error
  ) {
    status = error.localizedDescription
    releaseAudio()
  }
  func pictureInPictureController(
    _ controller: AVPictureInPictureController,
    restoreUserInterfaceForPictureInPictureStopWithCompletionHandler completionHandler: @escaping (
      Bool
    ) -> Void
  ) { completionHandler(surface.window != nil) }
  func pictureInPictureController(
    _ controller: AVPictureInPictureController, setPlaying playing: Bool
  ) {
    paused = !playing
    controller.invalidatePlaybackState()
  }
  func pictureInPictureControllerTimeRangeForPlayback(_ controller: AVPictureInPictureController)
    -> CMTimeRange
  { CMTimeRange(start: .zero, duration: .positiveInfinity) }
  func pictureInPictureControllerIsPlaybackPaused(_ controller: AVPictureInPictureController)
    -> Bool
  { paused }
  func pictureInPictureController(
    _ controller: AVPictureInPictureController,
    didTransitionToRenderSize newRenderSize: CMVideoDimensions
  ) {}
  func pictureInPictureController(
    _ controller: AVPictureInPictureController, skipByInterval skipInterval: CMTime,
    completion completionHandler: @escaping () -> Void
  ) { completionHandler() }
  private func draw() {
    let layer = surface.video
    if layer.status == .failed || layer.requiresFlushToResumeDecoding { layer.flush() }
    guard !paused, layer.isReadyForMoreMediaData else { return }
    let w = 720
    let h = compact ? 216 : 360
    var buffer: CVPixelBuffer?
    let attrs =
      [
        kCVPixelBufferCGImageCompatibilityKey: true,
        kCVPixelBufferCGBitmapContextCompatibilityKey: true,
      ] as CFDictionary
    guard
      CVPixelBufferCreate(nil, w, h, kCVPixelFormatType_32BGRA, attrs, &buffer) == kCVReturnSuccess,
      let b = buffer
    else { return }
    CVPixelBufferLockBaseAddress(b, [])
    let ctx = CGContext(
      data: CVPixelBufferGetBaseAddress(b), width: w, height: h, bitsPerComponent: 8,
      bytesPerRow: CVPixelBufferGetBytesPerRow(b), space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue
        | CGImageAlphaInfo.premultipliedFirst.rawValue)
    if let ctx {
      ctx.translateBy(x: 0, y: CGFloat(h))
      ctx.scaleBy(x: 1, y: -1)
      UIGraphicsPushContext(ctx)
      UIColor(red: 0.04, green: 0.08, blue: 0.16, alpha: 1).setFill()
      UIRectFill(CGRect(x: 0, y: 0, width: w, height: h))
      UIColor.magenta.setStroke()
      UIRectFrame(CGRect(x: 0, y: 0, width: w, height: h).insetBy(dx: 2, dy: 2))
      counter += 1
      let content = lines()
      let rows =
        content.isEmpty
        ? [
          "DRAFT LAB   •   PiP", "#\(counter)",
          String(format: "%.2f s", ProcessInfo.processInfo.systemUptime),
        ] : content
      for (i, row) in rows.prefix(compact ? 3 : 5).enumerated() {
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingTail
        (row as NSString).draw(
          in: CGRect(x: 22, y: 10 + i * 68, width: 676, height: 66),
          withAttributes: [
            .font: UIFont.monospacedSystemFont(ofSize: i == 1 ? 48 : 35, weight: .bold),
            .foregroundColor: (i == 0 ? UIColor.systemMint : UIColor.white).withAlphaComponent(
              alpha), .paragraphStyle: style,
          ])
      }
      UIGraphicsPopContext()
    }
    CVPixelBufferUnlockBaseAddress(b, [])
    var desc: CMVideoFormatDescription?
    var sample: CMSampleBuffer?
    guard
      CMVideoFormatDescriptionCreateForImageBuffer(
        allocator: kCFAllocatorDefault, imageBuffer: b, formatDescriptionOut: &desc) == noErr,
      let desc
    else { return }
    var timing = CMSampleTimingInfo(
      duration: CMTime(value: 1, timescale: 4),
      presentationTimeStamp: CMClockGetTime(CMClockGetHostTimeClock()), decodeTimeStamp: .invalid)
    guard
      CMSampleBufferCreateReadyWithImageBuffer(
        allocator: kCFAllocatorDefault, imageBuffer: b, formatDescription: desc,
        sampleTiming: &timing, sampleBufferOut: &sample) == noErr, let sample
    else { return }
    if let array = CMSampleBufferGetSampleAttachmentsArray(sample, createIfNecessary: true) {
      let attributes = unsafeBitCast(CFArrayGetValueAtIndex(array, 0), to: CFMutableDictionary.self)
      CFDictionarySetValue(
        attributes, Unmanaged.passUnretained(kCMSampleAttachmentKey_DisplayImmediately).toOpaque(),
        Unmanaged.passUnretained(kCFBooleanTrue).toOpaque())
    }
    layer.enqueue(sample)
  }
}
