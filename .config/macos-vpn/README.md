# macOS VPN kill switch (Tunnelblick + pf)

A pf firewall ruleset that blocks all traffic except the VPN tunnel, plus Tunnelblick scripts that briefly allow DNS while connecting, and a LaunchDaemon that keeps the rules loaded from boot.

## How it works

Tunnelblick runs per-configuration scripts as root at each stage:

- `pre-connect.sh` runs before a connection attempt.
- `connected.sh` runs on every successful connect, including after each successful reconnect.
- `reconnecting.sh` runs when OpenVPN loses the connection and starts retrying.
- `post-disconnect.sh` runs after the connection is closed.

Two catches. These scripts don't run for "Connect when computer starts" configurations, because Tunnelblick itself isn't running then. And a reconnect doesn't trigger `pre-connect.sh` or `post-disconnect.sh`, so you need `reconnecting.sh` too.

## Part 1: Kill switch with Tunnelblick

### 1. Create `/etc/pf.vpn.conf` with a toggleable anchor

```
vpn_ip    = "203.0.113.10"
vpn_port  = "1194"
vpn_proto = "udp"

set skip on lo0
block drop all
anchor "vpndns"
pass quick proto udp from any port { 67 68 } to any port { 67 68 }
pass out quick proto $vpn_proto to $vpn_ip port $vpn_port
pass quick on { utun0 utun1 utun2 utun3 utun4 utun5 utun6 utun7 utun8 utun9 }
```

- If the server's IP can change, replace `$vpn_ip` with `any`. That allows any host on that port, which is fine for something like 1194/udp. Don't do this if your VPN runs on 443/tcp, because it would let all HTTPS traffic through.
- Hotel and airport captive portals will be blocked, so turn the rules off to log in, then back on.
- Printers and other devices on your local network are blocked too. To allow them, add `pass quick to 192.168.1.0/24` with your LAN's subnet.

To test the ruleset manually before setting up the LaunchDaemon (Part 2):

```bash
sudo pfctl -e -f /etc/pf.vpn.conf   # kill switch on
sudo pfctl -f /etc/pf.conf          # off (restores macOS defaults)
```

Once the LaunchDaemon is installed, use the commands in [Turning it off temporarily](#turning-it-off-temporarily) instead.

### 2. Create the four Tunnelblick scripts

`pre-connect.sh` and `reconnecting.sh` (identical contents) open DNS:

```bash
#!/bin/bash
echo "pass out quick proto { udp tcp } to any port 53" | /sbin/pfctl -a vpndns -f - 2>/dev/null
exit 0
```

`connected.sh` and `post-disconnect.sh` (identical contents) close it:

```bash
#!/bin/bash
/sbin/pfctl -a vpndns -F rules 2>/dev/null
exit 0
```

Keep the `exit 0`: a failing `pre-connect.sh` aborts the connection.

### 3. Remove `persist-tun` from the `.ovpn` config

With `persist-tun`, routes and DNS stay pointed at the dead tunnel during a reconnect, so the DNS lookup never reaches your network and opening the anchor does nothing. Without it, Tunnelblick restores your normal DNS and routes while reconnecting, and pf still blocks everything except DNS and the VPN server.

**Tradeoff:** while reconnecting, DNS queries from any app can go out unencrypted. No other traffic gets out. To avoid that, add `persist-remote-ip` to the config. OpenVPN then reuses the server's resolved IP on reconnects, so DNS is only needed for the first connect. Drop the DNS line from `reconnecting.sh` in that case. This only breaks if the server's IP changes while you're connected.

### 4. Package as a `.tblk` and install

Create a folder named `MyVPN.tblk`. Put your `.ovpn`, cert and key files, and the four scripts inside, and run `chmod +x` on the scripts. Double-click the folder to install it; Tunnelblick will warn that it contains root scripts. Then set it to connect when Tunnelblick launches, and add Tunnelblick to your Login Items.

## Part 2: Load the rules at boot with a LaunchDaemon

macOS's own pf job loads `/etc/pf.conf` at boot and could overwrite your rules if it runs after yours, so make the daemon a small watchdog. It loads your ruleset at boot and re-applies it every 30 seconds if something has replaced it or turned pf off.

### 5. Create the watchdog script

Run `sudo mkdir -p /usr/local/sbin` if the folder doesn't exist, then `sudo nano /usr/local/sbin/pf-vpn.sh`:

```bash
#!/bin/bash
# Skip if the kill switch is intentionally turned off
[ -f /etc/pf.vpn.off ] && exit 0

if ! /sbin/pfctl -sr 2>/dev/null | grep -q 'anchor "vpndns"'; then
  /sbin/pfctl -E -f /etc/pf.vpn.conf    # our rules missing: load and enable
elif ! /sbin/pfctl -s info 2>/dev/null | grep -q 'Status: Enabled'; then
  /sbin/pfctl -E                        # rules present but pf off: enable
fi
exit 0
```

### 6. Create the LaunchDaemon

`sudo nano /Library/LaunchDaemons/local.pf-vpn.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>local.pf-vpn</string>
  <key>ProgramArguments</key>
  <array><string>/usr/local/sbin/pf-vpn.sh</string></array>
  <key>RunAtLoad</key><true/>
  <key>StartInterval</key><integer>30</integer>
</dict>
</plist>
```

### 7. Set ownership and permissions, then load it

These files run as root, so they must not be writable by your user account.

```bash
sudo chown root:wheel /usr/local/sbin/pf-vpn.sh /etc/pf.vpn.conf /Library/LaunchDaemons/local.pf-vpn.plist
sudo chmod 755 /usr/local/sbin/pf-vpn.sh
sudo chmod 644 /etc/pf.vpn.conf /Library/LaunchDaemons/local.pf-vpn.plist
sudo launchctl bootstrap system /Library/LaunchDaemons/local.pf-vpn.plist
```

macOS may show a "Background Items Added" notification the first time, which is expected.

### 8. Verify

After a reboot, `sudo pfctl -s info | head -1` should show `Status: Enabled`, and `sudo pfctl -sr` should list your rules, including `anchor "vpndns"`.

There will be a few seconds at boot before the daemon runs when traffic isn't blocked.

## Maintenance

### Turning it off temporarily

For a captive portal, for example. Without the flag file, the watchdog would re-enable the rules within 30 seconds.

```bash
sudo touch /etc/pf.vpn.off && sudo pfctl -f /etc/pf.conf    # off
sudo rm /etc/pf.vpn.off && sudo /usr/local/sbin/pf-vpn.sh   # back on
```

### Removing it completely

```bash
sudo launchctl bootout system/local.pf-vpn
sudo rm /Library/LaunchDaemons/local.pf-vpn.plist /usr/local/sbin/pf-vpn.sh
sudo pfctl -f /etc/pf.conf
```
