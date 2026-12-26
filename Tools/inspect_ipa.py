"""Offline integrity and Mach-O checks for the two unsigned iPhone archives."""
import argparse
import pathlib
import plistlib
import struct
import zipfile

from verify import check


def check_device(binary):
    # The device build explicitly sets ARCHS=arm64, so reject fat and simulator binaries.
    magic, cpu, _, kind, count, size, _, _ = struct.unpack_from("<8I", binary)
    check((magic, cpu, kind) == (0xfeedfacf, 0x100000c, 2), "thin arm64 Mach-O executable")
    offset = 32
    end = offset + size
    check(end <= len(binary), "load command bounds")
    platform = None
    for _ in range(count):
        command, length = struct.unpack_from("<II", binary, offset)
        check(length >= 8 and offset + length <= end, "load command size")
        if command == 0x32:  # LC_BUILD_VERSION
            check(length >= 24, "build version")
            platform = struct.unpack_from("<I", binary, offset + 8)[0]
        offset += length
    check(offset == end and platform == 2, "iOS device platform")


def inspect(path):
    with zipfile.ZipFile(path) as archive:
        names = archive.namelist()
        check(len(names) == len(set(names)) and archive.testzip() is None, "ZIP integrity")
        check(all(n.startswith("Payload/") and ".." not in n.split("/") for n in names), "payload paths")
        check(not any(n.endswith(".mobileprovision") for n in names), "unexpected provisioning")
        apps = {n.split("/")[1] for n in names if len(n.split("/")) > 2}
        check(len(apps) == 1, "app count")
        app = apps.pop()
        check(app in ("Slengine.app", "PictureOnly.app"), "unknown product")
        root = "Payload/" + app + "/"

        def bundle(prefix, product, kind):
            meta = plistlib.loads(archive.read(prefix + "Info.plist"))
            check(meta["CFBundleExecutable"] == product and meta["CFBundlePackageType"] == kind, "bundle metadata")
            binary = archive.getinfo(prefix + product)
            check(binary.external_attr >> 16 & 0o111, "executable permission")
            check_device(archive.read(binary))
            check("iPhoneOS" in meta["CFBundleSupportedPlatforms"], "platform")
            print(product, meta["CFBundleIdentifier"], "arm64 iPhoneOS", meta["MinimumOSVersion"])
            return meta

        host = bundle(root, app[:-4], "APPL")
        check("audio" in host["UIBackgroundModes"], "PiP background mode")
        plugins = {n.split(".appex/")[0] for n in names if ".appex/" in n}
        if app == "PictureOnly.app":
            check(not plugins and "SharedGroup" not in host and "BroadcastID" not in host, "standalone build")
            return
        check(plugins == {root + "PlugIns/Broadcast"}, "broadcast extension path")
        ext = bundle(root + "PlugIns/Broadcast.appex/", "Broadcast", "XPC!")
        check(ext["CFBundleIdentifier"].startswith(host["CFBundleIdentifier"] + "."), "bundle prefix")
        check(host["BroadcastID"] == ext["CFBundleIdentifier"], "broadcast picker")
        check(host["SharedGroup"] == ext["SharedGroup"] and host["SharedGroup"].startswith("group."), "group configuration")
        attrs = ext["NSExtension"]
        check(attrs["NSExtensionPointIdentifier"] == "com.apple.broadcast-services-upload", "extension point")
        check(attrs["NSExtensionAttributes"]["RPBroadcastProcessMode"] == "RPBroadcastProcessModeSampleBuffer", "sample buffers")
        check(attrs["NSExtensionPrincipalClass"] == "Broadcast.SampleHandler", "principal class")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("files", type=pathlib.Path, nargs="+")
    for item in cli.parse_args().files:
        inspect(item)
