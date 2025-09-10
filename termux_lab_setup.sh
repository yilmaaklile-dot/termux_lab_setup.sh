#!/bin/bash
# Termux Non-Root Lab Setup Script

echo "[*] Updating Termux packages..."
pkg update -y && pkg upgrade -y

echo "[*] Installing essential networking & pen-testing tools..."
pkg install git python nmap dnsutils curl wget tor openssh unzip tar termux-api -y

# Install pen-testing tools
echo "[*] Installing SQLMap..."
git clone --depth 1 https://github.com/sqlmapproject/sqlmap.git ~/sqlmap

echo "[*] Installing Hydra..."
git clone --depth 1 https://github.com/vanhauser-thc/thc-hydra.git ~/thc-hydra

echo "[*] Installing John the Ripper..."
git clone --depth 1 https://github.com/openwall/john.git ~/john

echo "[*] Installing Hashcat..."
pkg install hashcat -y

# Create the non-root dashboard
echo "[*] Creating Termux dashboard script..."
cat > ~/termux_lab.sh << 'EOF'
#!/bin/bash
# Termux Non-Root Networking & Security Lab Dashboard

get_local_ip() {
    if command -v termux-wifi-connectioninfo >/dev/null 2>&1; then
        LOCAL_IP=$(termux-wifi-connectioninfo | grep -oP '"ip":"\K[^"]+')
    else
        LOCAL_IP=$(ifconfig wlan0 2>/dev/null | grep 'inet ' | awk '{print $2}')
    fi
    [ -z "$LOCAL_IP" ] && LOCAL_IP="Unavailable"
}

get_subnet() {
    if [ "$LOCAL_IP" != "Unavailable" ]; then
        SUBNET=$(echo $LOCAL_IP | awk -F. '{print $1"."$2"."$3".0/24"}')
    else
        SUBNET="Unavailable"
    fi
}

check_speed() {
    echo "Measuring approximate download speed..."
    SPEED=$(curl -o /dev/null -s -w '%{speed_download}' http://speedtest.tele2.net/1MB.zip)
    SPEED_MB=$(echo "scale=2; $SPEED/1024/1024" | bc)
    echo "Approx. download speed: $SPEED_MB MB/s"
}

show_net_info() {
    get_local_ip
    get_subnet
    PUB_IP=$(curl -s ifconfig.me)
    echo "-------------------------------------------"
    echo "Local IP: $LOCAL_IP"
    echo "Subnet: $SUBNET"
    echo "Public IP: $PUB_IP"
    echo "Gateway: Cannot detect on non-root"
    echo "DNS: Cannot detect on non-root"
    check_speed
    echo "-------------------------------------------"
}

show_menu() {
    clear
    echo "==========================================="
    echo "      Termux Non-Root Networking & Security Lab"
    echo "==========================================="
    show_net_info
    echo "1) Show public IP"
    echo "2) Show full network info"
    echo "3) Scan LAN (nmap)"
    echo "4) Scan localhost ports (nmap)"
    echo "5) Show active connections (ss)"
    echo "6) Start Tor"
    echo "7) Test Tor connection"
    echo "8) Ping a host"
    echo "9) Traceroute a host"
    echo "10) Quick curl request"
    echo "11) Quick wget download"
    echo "12) SSH connect"
    echo "13) Whois lookup"
    echo "14) SQLMap help"
    echo "15) Hydra help"
    echo "16) John help"
    echo "17) Hashcat help"
    echo "18) Netcat (ncat) scan / listen"
    echo "19) Fast Nmap subnet scan"
    echo "20) DNS lookup (dig / nslookup)"
    echo "0) Exit"
    echo "==========================================="
    echo -n "Enter choice [0-20]: "
}

while true; do
    show_menu
    read CHOICE
    case $CHOICE in
        1) curl ifconfig.me ;;
        2) show_net_info ;;
        3)
            if [ "$SUBNET" != "Unavailable" ]; then
                nmap -sn $SUBNET
            else
                echo "Local subnet unavailable."
            fi
        ;;
        4) nmap -sT localhost ;;
        5) ss -tuln ;;
        6) tor & echo "Tor started in background." ;;
        7)
            echo "Checking Tor connection..."
            TOR_JSON=$(torsocks curl -s https://check.torproject.org/api/ip)
            IS_TOR=$(echo $TOR_JSON | grep -o '"IsTor":true')
            TOR_IP_ADDR=$(echo $TOR_JSON | grep -oP '"IP":"\K[^"]+')
            if [ "$IS_TOR" = '"IsTor":true' ]; then
                echo "✅ Tor is working!"
                echo "Your Tor IP: $TOR_IP_ADDR"
            else
                echo "❌ Tor does not appear to be working."
            fi
        ;;
        8) read -p "Enter host to ping: " HOST; ping -c 4 $HOST ;;
        9) read -p "Enter host for traceroute: " HOST; traceroute $HOST ;;
        10) read -p "Enter URL for curl: " URL; curl -I $URL ;;
        11) read -p "Enter URL to download with wget: " URL; wget $URL ;;
        12) read -p "Enter SSH target (user@host): " SSH_TARGET; ssh $SSH_TARGET ;;
        13) read -p "Enter domain for whois: " DOMAIN; whois $DOMAIN ;;
        14) ~/sqlmap/sqlmap.py -h ;;
        15) ~/thc-hydra/hydra -h ;;
        16) ~/john/run/john --help ;;
        17) hashcat --help ;;
        18)
            read -p "Enter host/IP for Netcat (ncat) scan/listen: " HOST
            read -p "Enter port (or range, e.g., 80-100): " PORT
            echo "1) Connect to host  2) Listen on port"
            read -p "Choice: " NC_CHOICE
            if [ "$NC_CHOICE" = "1" ]; then
                ncat $HOST $PORT
            else
                ncat -l -p $PORT
            fi
        ;;
        19)
            read -p "Enter subnet for fast Nmap scan (e.g., 192.168.1.0/24): " MS_SUB
            read -p "Enter ports (e.g., 22,80,1-1000): " MS_PORT
            nmap -T4 -p $MS_PORT $MS_SUB
        ;;
        20)
            read -p "Enter domain for DNS lookup: " DOMAIN
            echo "dig results:"
            dig $DOMAIN
            echo ""
            echo "nslookup results:"
            nslookup $DOMAIN
        ;;
        0) echo "Exiting..."; break ;;
        *) echo "Invalid choice. Try again." ;;
    esac
    echo ""
    read -p "Press Enter to continue..."
done
EOF

chmod +x ~/termux_lab.sh

echo "[*] Setup complete! Run your dashboard with: ~/termux_lab.sh"
