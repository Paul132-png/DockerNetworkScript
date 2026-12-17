#!/bin/bash

function up() {

	down 2>/dev/null

	docker network create --subnet 10.10.10.0/24 LAN1
	docker network create --subnet 20.20.20.0/24 LAN2
	docker network create --subnet 172.16.1.0/24 LAN3
	docker network create --subnet 30.30.30.0/24 LINK12
	docker network create --subnet 40.40.40.0/24 LINK23
	docker network create --subnet 50.50.50.0/24 LINK13



	docker run -itd --name r1 --network LAN1 --ip 10.10.10.2 --cap-add NET_ADMIN \
		--cap-add SYS_ADMIN --sysctl net.ipv4.ip_forward=1 \
		 quay.io/frrouting/frr:10.4.5
	docker exec r1 sed -i 's/^ospfd=no/ospfd=yes/' /etc/frr/daemons
	docker cp /home/paul/DockerScripts/r1.conf r1:/etc/frr/frr.conf
 	docker restart r1
	docker network connect --ip 30.30.30.2 LINK12 r1
	docker network connect --ip 50.50.50.2 LINK13 r1



	docker run -itd --name r2 --network LAN2 --ip 20.20.20.2 --cap-add NET_ADMIN \
                --cap-add SYS_ADMIN --sysctl net.ipv4.ip_forward=1 \
                 quay.io/frrouting/frr:10.4.5
        docker exec r2 sed -i 's/^ospfd=no/ospfd=yes/' /etc/frr/daemons
	docker cp /home/paul/DockerScripts/r2.conf r2:/etc/frr/frr.conf
        docker restart r2
        docker network connect --ip 30.30.30.3 LINK12 r2
	docker network connect --ip 40.40.40.3 LINK23 r2



	docker run -itd --name r3 --network LAN3 --ip 172.16.1.2 --cap-add NET_ADMIN \
                --cap-add SYS_ADMIN --sysctl net.ipv4.ip_forward=1 \
                 quay.io/frrouting/frr:10.4.5
        docker exec r3 sed -i 's/^ospfd=no/ospfd=yes/' /etc/frr/daemons
        docker cp /home/paul/DockerScripts/r3.conf r3:/etc/frr/frr.conf
        docker restart r3
	docker network connect --ip 40.40.40.4 LINK23 r3
	docker network connect --ip 50.50.50.4 LINK13 r3


	docker run -itd --name client1 --network LAN1 \
		--cap-add NET_ADMIN alpine
	docker exec client1 ip route add 20.20.20.0/24 via 10.10.10.2
	docker exec client1 ip route add 172.16.1.0/24 via 10.10.10.2
	docker exec client1 sh -c 'echo "nameserver 20.20.20.22" > /etc/resolv.conf'



	docker run -itd --name client2 --network LAN1 \
        	--cap-add NET_ADMIN nicolaka/netshoot
	docker exec client2 ip route add 20.20.20.0/24 via 10.10.10.2
	docker exec client2 ip route add 172.16.1.0/24 via 10.10.10.2
	docker exec client2 sh -c 'echo "nameserver 20.20.20.22" > /etc/resolv.conf'


	docker run -itd --name client3 --network LAN3 \
                --cap-add NET_ADMIN nicolaka/netshoot
        docker exec client3 ip route add 20.20.20.0/24 via 172.16.1.2
        docker exec client3 ip route add 10.10.10.0/24 via 172.16.1.2
        docker exec client3 sh -c 'echo "nameserver 20.20.20.22" > /etc/resolv.conf'


	docker run -itd --name web --network LAN2 --ip 20.20.20.20 \
		--cap-add NET_ADMIN --dns=20.20.20.100 nginx:alpine
	docker exec web ip route add 10.10.10.0/24 via 20.20.20.2
	docker exec web ip route add 172.16.1.0/24 via 20.20.20.2
	docker exec web sh -c 'echo "nameserver 20.20.20.22" > /etc/resolv.conf'



	docker run -itd --name db --network LAN2 --ip 20.20.20.21 \
        	--cap-add NET_ADMIN redis:alpine
	docker exec db ip route add 10.10.10.0/24 via 20.20.20.2
	docker exec db ip route add 172.16.1.0/24 via 20.20.20.2
	docker exec db sh -c 'echo "nameserver 20.20.20.22" > /etc/resolv.conf'



	docker run -itd --rm --name dns --network LAN2 --ip 20.20.20.22 \
		--cap-add NET_ADMIN quay.io/4km3/dnsmasq --conf-file=/dev/null \
		--listen-address 20.20.20.22 --no-resolv --server=8.8.8.8 \
		--log-queries --log-facility=-
	docker exec dns ip route add 10.10.10.0/24 via 20.20.20.2
	docker exec dns ip route add 172.16.1.0/24 via 20.20.20.2

}

function down() {
	docker rm -f r1 r2 r3 client1 client2 client3 web db dns
	docker network rm -f LAN1 LAN2 LAN3 LINK12 LINK23 LINK13
}

function traffic() {
	stop_traffic 2>/dev/null

	docker exec -d client1 sh -c 'while true; do wget -qO- http://20.20.20.20 >/dev/null; sleep 3; done'
	docker exec -d client2 sh -c 'while true; do ping -c 2 20.20.20.21 >/dev/null; sleep 2; done'
	docker exec -d client3 sh -c 'while true; do nslookup google.com >/dev/null; sleep 4; done'
}


function stop_traffic(){
	docker exec client1 pkill -f 'while true'
	docker exec client2 pkill -f  'while true'
	docker exec client3 pkill -f 'while true'
}



case "$1" in
	up) up ;;
	down) down ;;
	start) traffic ;;
	stop) stop_traffic ;;
	*) echo "Folosire: $0 {up|down|start|stop}" ;;
esac

