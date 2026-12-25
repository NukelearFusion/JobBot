"""Добавленный сайт не должен завести бота в локальную сеть."""
import http.server
import os
import sys
import threading
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from test_site_audit import b  # noqa: E402


class LocalNetworkTest(unittest.TestCase):
    def setUp(self):
        self.asked = asked = []

        class Handler(http.server.BaseHTTPRequestHandler):
            def do_GET(self):
                asked.append(self.path)
                target = {"/local": f"http://127.0.0.2:{self.server.server_port}/x", "/file": "ftp://127.0.0.1/x"}
                self.send_response(302 if self.path in target else 200)
                if self.path in target:
                    self.send_header("Location", target[self.path])
                self.end_headers()
                self.wfile.write(b"page")

            def log_message(self, *args):
                pass

        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)
        threading.Thread(target=server.serve_forever, args=(0.01,), daemon=True).start()
        self.url = f"http://localhost:{server.server_port}"

    def test_addresses(self):
        for ip in ("127.0.0.1", "10.0.0.1", "192.168.0.1", "172.16.0.1", "169.254.169.254", "100.64.0.1", "0.0.0.0",
                   "224.0.0.1", "::1", "fe80::1%1", "fd00::1", "::ffff:192.168.0.1"):
            with self.subTest(ip):
                self.assertFalse(b.is_public(ip))
        for ip in ("8.8.8.8", "2606:4700:4700::1111"):
            self.assertTrue(b.is_public(ip))

    def test_name_of_a_local_address_is_refused(self):
        with self.assertRaisesRegex(b.LocalAddress, "локальную сеть"):
            b.fetch_page(self.url)
        self.assertEqual(self.asked, [])

    def test_redirects(self):
        with mock.patch.object(b, "is_public", lambda ip: ip in ("127.0.0.1", "::1")):
            self.assertEqual(b.fetch_page(self.url)[0], "page")
            with self.assertRaisesRegex(b.LocalAddress, "локальную сеть"):
                b.fetch_page(self.url + "/local")
            with self.assertRaises(OSError):
                b.fetch_page(self.url + "/file")
        self.assertEqual(self.asked, ["/", "/local", "/file"])


if __name__ == "__main__":
    unittest.main()
