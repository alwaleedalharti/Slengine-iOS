import Darwin
import Foundation

func wifiAddress() -> String? {
  var start: UnsafeMutablePointer<ifaddrs>?
  guard getifaddrs(&start) == 0, let first = start else { return nil }
  defer { freeifaddrs(first) }
  var ptr = start
  while let current = ptr {
    let info = current.pointee
    ptr = info.ifa_next
    guard String(cString: info.ifa_name) == "en0", let addr = info.ifa_addr,
      addr.pointee.sa_family == UInt8(AF_INET)
    else { continue }
    var buf = [CChar](repeating: 0, count: Int(NI_MAXHOST))
    if getnameinfo(
      addr, socklen_t(addr.pointee.sa_len), &buf, socklen_t(buf.count), nil, 0, NI_NUMERICHOST) == 0
    {
      return String(cString: buf)
    }
  }
  return nil
}
