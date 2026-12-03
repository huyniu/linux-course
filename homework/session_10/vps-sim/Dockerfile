# "VPS" Ubuntu 22.04 gia lap bang container (may cua ban khong chay duoc VirtualBox vi Hyper-V dang bat)
FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive container=docker
RUN apt-get update && apt-get install -y --no-install-recommends \
        systemd systemd-sysv dbus openssh-server ufw iptables sudo curl ca-certificates \
        iproute2 iputils-ping nano less lsb-release gnupg kmod \
    && rm -rf /var/lib/apt/lists/* \
    # Bo cac unit khong can trong container
    && systemctl mask systemd-logind.service getty.target console-getty.service systemd-udevd.service \
    && systemctl enable ssh
# Nhu VPS cloud: nha cung cap gan san SSH key cho root
COPY provider_key.pub /root/.ssh/authorized_keys
RUN chmod 700 /root/.ssh && chmod 600 /root/.ssh/authorized_keys && echo "quickbite-vps" > /etc/hostname
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
