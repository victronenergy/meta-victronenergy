#! /usr/bin/python3

# run with: python3 -m unittest test_netmon.py

import importlib.machinery
import importlib.util
import os
import struct
import unittest
from unittest import mock

path = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'netmon')
loader = importlib.machinery.SourceFileLoader('netmon', path)
netmon = importlib.util.module_from_spec(
    importlib.util.spec_from_loader('netmon', loader))
loader.exec_module(netmon)

IFACES = { 1: ('lo', 772), 2: ('eth0', 1), 3: ('wlan0', 1) }

def addr_msg(idx, attr=b''):
    # nlmsghdr, ifaddrmsg, then attributes, padded as the kernel does
    mlen = 24 + len(attr)
    msg = struct.pack('=IHHII', mlen, 20, 0, 0, 0)
    msg += struct.pack('=BBBBI', 2, 24, 0, 0, idx) + attr
    return msg + b'\0' * (-mlen % 4)

class TestEthernetAddrChanged(unittest.TestCase):
    @mock.patch.object(netmon, 'get_iface', lambda idx: IFACES[idx])
    def test_messages(self):
        tests = [
            ('lo',              addr_msg(1),                    False),
            ('eth0',            addr_msg(2),                    True),
            ('wlan0',           addr_msg(3),                    True),
            ('lo then eth0',    addr_msg(1) + addr_msg(2),      True),
            ('eth0 then lo',    addr_msg(2) + addr_msg(1),      True),
            # nlmsg_len not a multiple of 4
            ('padded lo, eth0', addr_msg(1, b'\5\0\10\0\1') + addr_msg(2),
                                                                True),
        ]

        for name, buf, changed in tests:
            with self.subTest(name):
                self.assertEqual(netmon.ethernet_addr_changed(buf), changed)

    def test_interface_gone(self):
        self.assertFalse(netmon.ethernet_addr_changed(addr_msg(99999)))

if __name__ == '__main__':
    unittest.main()
