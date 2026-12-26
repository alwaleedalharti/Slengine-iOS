"""Test the independent device-archive gate with generated metadata and headers."""
import io
import plistlib
import struct
import unittest
import zipfile
from pathlib import Path

from inspect_ipa import inspect


def fixture(product, *, plugin=True, platform=2, extension_id="test.host.broadcast"):
    output = io.BytesIO()
    root = "Payload/" + product + ".app/"
    with zipfile.ZipFile(output, "w") as z:
        def add(prefix, name, config, identifier, os_code):
            info = plistlib.loads(Path("Config/" + config + ".plist").read_bytes())
            info.update(CFBundleIdentifier=identifier, CFBundleExecutable=name,
                        CFBundleSupportedPlatforms=["iPhoneOS"], MinimumOSVersion="17.0")
            if config != "Solo":
                info.update(SharedGroup="group.test")
            if config == "Host":
                info.update(BroadcastID="test.host.broadcast")
            if config == "Broadcast":
                info["NSExtension"]["NSExtensionPrincipalClass"] = "Broadcast.SampleHandler"
            z.writestr(prefix + "Info.plist", plistlib.dumps(info))
            item = zipfile.ZipInfo(prefix + name)
            item.external_attr = 0o100755 << 16
            z.writestr(item, struct.pack("<14I", 0xfeedfacf, 0x100000c, 0, 2, 1, 24,
                                        0, 0, 0x32, 24, os_code, 0, 0, 0))
        add(root, product, "Solo" if product == "PictureOnly" else "Host", "test.host", platform)
        if plugin:
            add(root + "PlugIns/Broadcast.appex/", "Broadcast", "Broadcast", extension_id, 2)
    output.seek(0)
    return output


class DeviceArchive(unittest.TestCase):
    def test_both_shapes(self):
        inspect(fixture("PictureOnly", plugin=False))
        inspect(fixture("Slengine"))

    def test_reject_wrong_target(self):
        for stream in (fixture("PictureOnly"), fixture("Slengine", plugin=False),
                       fixture("Slengine", extension_id="test.other.ext"),
                       fixture("Slengine", platform=7)):
            with self.assertRaises(SystemExit):
                inspect(stream)


if __name__ == "__main__":
    unittest.main()
