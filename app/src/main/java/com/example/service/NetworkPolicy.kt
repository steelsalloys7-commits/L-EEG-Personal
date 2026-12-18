package com.example.service

import com.example.BuildConfig
import java.net.URI

enum class NetProfile { OFFLINE, LAN, ONLINE;
    companion object {
        fun parse(name: String): NetProfile = entries.firstOrNull { it.name.equals(name, true) } ?: OFFLINE
    }
}

/** Runtime host policy per build flavor. Anything not explicitly allowed is denied. */
object NetworkPolicy {
    val ONLINE_HOSTS = setOf("discoveryprovider.audius.co")

    fun current(): NetProfile = NetProfile.parse(BuildConfig.NET_PROFILE)

    fun isAllowed(profile: NetProfile, url: String): Boolean {
        val uri = try { URI(url) } catch (_: Exception) { return false }
        val host = uri.host?.lowercase() ?: return false
        if (uri.userInfo != null) return false
        val scheme = uri.scheme?.lowercase() ?: return false
        return when (profile) {
            NetProfile.OFFLINE -> false
            NetProfile.LAN -> (scheme == "http" || scheme == "https") && isLoopbackOrPrivate(host)
            NetProfile.ONLINE -> scheme == "https" && host in ONLINE_HOSTS
        }
    }

    fun isLoopbackOrPrivate(host: String): Boolean {
        if (host == "localhost" || host == "127.0.0.1" || host == "[::1]" || host.endsWith(".local")) return true
        val p = host.split(".")
        if (p.size != 4) return false
        val o = p.map { it.toIntOrNull() ?: return false }
        if (o.any { it !in 0..255 }) return false
        return o[0] == 10 || (o[0] == 172 && o[1] in 16..31) || (o[0] == 192 && o[1] == 168)
    }
}
