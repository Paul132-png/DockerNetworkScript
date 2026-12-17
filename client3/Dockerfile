FROM ubuntu:22.04

ENV DEBIAN_FORNTEND=noninteractive

RUN apt update && apt install -y openssh-server \
	&& mkdir -p /run/sshd \
	&& useradd -m -s /bin/bash host \
	&& echo 'host:Parola123' | chpasswd

EXPOSE 22

CMD ["/usr/sbin/sshd", "-D"]
