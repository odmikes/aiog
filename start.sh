#!/bin/sh
 
clean_files() {
        # Установка root
        echo "root:{password}" | chpasswd
        # Просто метаинфа
        echo "\n========================\nDateSetup=`date`\nID={service_id}\nDomain={domain}\nOS_image={os_template}\nOS_template=Ubuntu 24\nHostname={hostname}\nPassword=\nSSHKEY=\nHASH=\nIP={ip}\nGateway={gateway}\nNetmask={netmask}\nDNS={dns}\nIPv6={ip6}\nGateway6={gateway6}\nNetmask6={netmask6}\nDNS6={dns6}\nLocale={locale}\nCountry={dc_country}\n========================\n"
        #Не спрашивать у пользователя, запуск команд
        export DEBIAN_FRONTEND=noninteractive
        journalctl --rotate; journalctl --vacuum-time=1s
        sed -r -i '/sh \/dev\/sda/d' /etc/rc.local; sed -i 2d /etc/hosts
        rm -rf /var/log/installer/ /var/log/wtmp.db /var/log/dmesg.* /etc/ssh/*key* /root/.bash_history /root/.ssh/authorized_keys /root/.wget-hsts /root/.viminfo /root/.python_history /var/log/journal/* /var/log/kern.log /var/log/syslog /var/log/auth.log
        ssh-keygen -A
}
 
 
# disk_format() {
#         fdisk /dev/vda <<EOF
# d
# n
# p
# 1
 
 
# w
# EOF
# }
 
# resize_fs() {
# partx -u /dev/vda
# resize2fs /dev/vda1
# }
resize_fs() {
    pvresize $(pvs --noheadings -o pv_name | head -n1)
    lvextend -l +100%FREE $(lvs --noheadings -o lv_path | head -n1)
    resize2fs $(lvs --noheadings -o lv_path | head -n1)
}
 
network_configure() {
 
cat > /etc/hostname << EOF
{domain}
EOF

if [ '{ip}' != 'no' ] && [ '{ip6}' != 'no' ]; then
echo "Configure IP4 and IP6"
NET_MASK=`ipcalc {ip}/{netmask}| grep Netmask | awk {'print $4'}`
cat > /etc/netplan/01-netcfg.yaml << EOF
network:
  version: 2
  renderer: networkd
  ethernets:
    ens3:
      addresses: [ "{ip}/$NET_MASK" ]
      addresses: [ "{ip6}/{netmask6}" ]
      nameservers:
          addresses:
              - "{dns}"
              - "{dns6}" 
      routes:
        - to: default
          via: {gateway}
        - to: default
          via: {gateway6}
          on-link: true
EOF

elif [ '{ip}' != 'no' ]; then
echo "Configure IP4"
NET_MASK=`ipcalc {ip}/{netmask}| grep Netmask | awk {'print $4'}`
cat > /etc/netplan/01-netcfg.yaml << EOF
network:
  version: 2
  renderer: networkd
  ethernets:
    ens3:
      addresses: [ "{ip}/$NET_MASK" ]
      nameservers:
          addresses:
              - "{dns}"
              - "1.1.1.1"
      routes:
        - to: default
          via: {gateway}
          on-link: true
EOF

elif [ '{ip6}' != 'no' ]; then
echo "Configure IP6"
cat > /etc/netplan/01-netcfg.yaml << EOF
network:
  version: 2
  renderer: networkd
  ethernets:
    ens3:
      addresses: [ "{ip6}/{netmask6}" ]
      nameservers:
          addresses:
              - "{dns6}" 
      routes:
        - to: default
          via: {gateway6}
          on-link: true
EOF
else
echo "ip config error"
cat > /etc/netplan/01-netcfg.yaml << EOF
network:
  version: 2
  renderer: networkd
  ethernets:
    ens3:
      addresses: 
      nameservers:
          addresses:
              - "{dns}"
      routes:
        - to: default
          via: 
          on-link: true
EOF

fi

chmod 600 /etc/netplan/01-netcfg.yaml
sed -i '$d' /etc/networks
netplan generate && netplan apply
ping -c4 {gateway}

cat >> /etc/sysctl.conf << EOF
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=bbr
EOF

if [ '{dc_country}' = 'ru' ]; then
    echo "ru.archive.ubuntu.com"
elif [ '{dc_country}' = 'nl' ]; then
    sed -i "s/ru.archive.ubuntu.com/nl.archive.ubuntu.com/g" /etc/apt/sources.list.d/ubuntu.sources
fi
apt update -y -qq --fix-missing
}

ssh_keys() {
mkdir -p /root/.ssh
cat >> /root/.ssh/authorized_keys << EOF
{sshkey}
EOF
}
#!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
#!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
#!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
echo "hello world" >> /etc/motd
#!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
#!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
#!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!

clean_files >> /var/log/postinstall.log
disk_format >> /var/log/postinstall.log
resize_fs >> /var/log/postinstall.log
ssh_keys >> /var/log/postinstall.log
network_configure >> /var/log/postinstall.log
if [ -f /var/lib/landscape/landscape-sysinfo.cache ]; then landscape-sysinfo > /var/lib/landscape/landscape-sysinfo.cache; fi
reboot