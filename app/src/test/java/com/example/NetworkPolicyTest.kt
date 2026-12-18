package com.example

import com.example.service.NetProfile
import com.example.service.NetworkPolicy
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class NetworkPolicyTest {
    private fun ok(p: NetProfile, u: String) = NetworkPolicy.isAllowed(p, u)

    @Test fun `offline denies everything`() {
        assertFalse(ok(NetProfile.OFFLINE, "http://127.0.0.1:8420/api/state"))
        assertFalse(ok(NetProfile.OFFLINE, "https://discoveryprovider.audius.co/v1"))
    }

    @Test fun `lan allows loopback and private ranges only`() {
        assertTrue(ok(NetProfile.LAN, "http://127.0.0.1:8420/api/state"))
        assertTrue(ok(NetProfile.LAN, "http://192.168.1.20:8420/"))
        assertTrue(ok(NetProfile.LAN, "http://172.16.0.5/"))
        assertTrue(ok(NetProfile.LAN, "http://steels.local:8420/"))
        assertFalse(ok(NetProfile.LAN, "http://172.32.0.5/"))
        assertFalse(ok(NetProfile.LAN, "http://8.8.8.8/"))
        assertFalse(ok(NetProfile.LAN, "https://discoveryprovider.audius.co/"))
        assertFalse(ok(NetProfile.LAN, "http://user:pw@192.168.1.2/"))
        assertFalse(ok(NetProfile.LAN, "ftp://192.168.1.2/"))
        assertFalse(ok(NetProfile.LAN, "http://192.168.1.999/"))
    }

    @Test fun `online allows https allowlisted hosts only`() {
        assertTrue(ok(NetProfile.ONLINE, "https://discoveryprovider.audius.co/v1/tracks/search?query=a"))
        assertFalse(ok(NetProfile.ONLINE, "http://discoveryprovider.audius.co/v1"))
        assertFalse(ok(NetProfile.ONLINE, "https://evil.example/"))
        assertFalse(ok(NetProfile.ONLINE, "https://discoveryprovider.audius.co@evil.example/"))
        assertFalse(ok(NetProfile.ONLINE, "http://127.0.0.1:8420/"))
    }

    @Test fun `unknown profile name falls back to offline`() {
        assertTrue(NetProfile.parse("bogus") == NetProfile.OFFLINE)
    }
}
