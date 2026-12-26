import CoreImage
import DraftKit
import Foundation
import ImageIO
import Network

// Ephemeral browser source. Only created on explicit consent for this broadcast.
final class Relay {
  private let queue = DispatchQueue(label: "local.slengine.output")
  private let listener: NWListener
  private var clients = [ObjectIdentifier: NWConnection]()
  private var latest = Data(), ready: UInt16?
  private let route: String, mode: Output
  private let context = CIContext(options: [.cacheIntermediates: false])
  private var last = -Double.infinity
  var port: UInt16? { queue.sync { ready } }
  init(_ ticket: Ticket) throws {
    let params = NWParameters.tcp
    params.requiredInterfaceType = .wifi
    params.acceptLocalOnly = true
    listener = try NWListener(using: params, on: .any)
    route = "/" + ticket.link.uuidString + "/"
    mode = ticket.output
    listener.stateUpdateHandler = { [weak self] state in
      guard let self else { return }
      if case .ready = state { self.ready = self.listener.port?.rawValue } else { self.ready = nil }
    }
    listener.newConnectionHandler = { [weak self] c in self?.serve(c) }
    listener.start(queue: queue)
  }
  func frame(_ image: CIImage, pts: Double) {
    guard mode == .smooth30 || mode == .sharpHD, pts - last >= (mode == .smooth30 ? 0.033 : 0.05),
      queue.sync(execute: { !clients.isEmpty || demand > 0 })
    else { return }
    last = pts
    let scale = min(1, (mode == .smooth30 ? 640 : 960) / image.extent.width)
    let small = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    guard
      let data = context.jpegRepresentation(
        of: small, colorSpace: CGColorSpaceCreateDeviceRGB(),
        options: [
          CIImageRepresentationOption(
            rawValue: kCGImageDestinationLossyCompressionQuality as String): mode == .smooth30
            ? 0.44 : 0.58
        ])
    else { return }
    queue.sync {
      latest = data
      demand = max(0, demand - 1)
    }
  }
  private var demand = 0
  func board(_ d: Draft) {
    guard mode == .board else { return }
    let raw = [
      d.map, d.picks.prefix(3).joined(separator: "  •  "),
      d.picks.suffix(3).joined(separator: "  •  "), "BAN   " + d.bans.joined(separator: " "),
    ]
    let data = Data(raw.joined(separator: "\n").utf8)
    queue.sync { latest = data }
  }
  func pause() {
    queue.sync {
      latest = Data()
      demand = 0
    }
  }
  func stop() {
    queue.sync {
      listener.cancel()
      latest = Data()
      ready = nil
      for c in clients.values { c.cancel() }
      clients.removeAll()
    }
  }
  private func serve(_ c: NWConnection) {
    guard clients.count < 6 else {
      c.cancel()
      return
    }
    let id = ObjectIdentifier(c)
    clients[id] = c
    c.start(queue: queue)
    queue.asyncAfter(deadline: .now() + 3) { [weak self, weak c] in
      c?.cancel()
      if let c { self?.clients[ObjectIdentifier(c)] = nil }
    }
    c.receive(minimumIncompleteLength: 1, maximumLength: 4096) {
      [weak self, weak c] data, _, _, _ in
      guard let self, let c else { return }
      let request = String(decoding: data ?? Data(), as: UTF8.self)
      let board = self.mode == .board
      let type: String
      let body: Data
      if request.hasPrefix("GET " + self.route + " HTTP/") {
        let js =
          board
          ? "let r=await fetch('frame');v.textContent=await r.text()"
          : "let r=await fetch('frame');let b=await r.blob();if(b.size){let old=v.src;v.src=URL.createObjectURL(b);URL.revokeObjectURL(old)}else{v.removeAttribute('src')}"
        let page = """
          <!doctype html><meta charset=utf-8><style>body{margin:0}pre{color:white;font:bold 4vw monospace;background:#07162cdd;padding:2vw}img{width:100%}</style>
          \(board ? "<pre id=v></pre>":"<img id=v>")<script>async function tick(){try{\(js)}catch(e){v.removeAttribute('src');v.textContent=''}setTimeout(tick,\(board ? 300:30))}tick()</script>
          """
        type = "text/html"
        body = Data(page.utf8)
        self.demand = 6
      } else if request.hasPrefix("GET " + self.route + "frame HTTP/") {
        type = board ? "text/plain; charset=utf-8" : "image/jpeg"
        body = self.latest
        self.demand = 6
      } else {
        c.cancel()
        self.clients[id] = nil
        return
      }
      let header =
        "HTTP/1.1 200 OK\r\nCache-Control: no-store\r\nReferrer-Policy: no-referrer\r\nContent-Type: \(type)\r\nContent-Length: \(body.count)\r\nConnection: close\r\n\r\n"
      c.send(
        content: Data(header.utf8) + body,
        completion: .contentProcessed { [weak self] _ in
          c.cancel()
          self?.clients[id] = nil
        })
    }
  }
}
