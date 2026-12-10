#!/bin/bash

function up() {

	down 2>/dev/null

	docker network create --subnet 10.10.10.0/24 LAN1
	docker network create --subnet 20.20.20.0/24 LAN2


	docker run -itd --name router --network LAN1 --ip 10.10.10.2 --cap-add NET_ADMIN \
		--sysctl net.ipv4.ip_forward=1 alpine sleep infinity
	docker network connect --ip 20.20.20.2 LAN2 router



	docker run -itd --name client1 --network LAN1 \
		--cap-add NET_ADMIN alpine
	docker exec client1 ip route add 20.20.20.0/24 via 10.10.10.2



	docker run -itd --name client2 --network LAN1 \
        	--cap-add NET_ADMIN nicolaka/netshoot
	docker exec client2 ip route add 20.20.20.0/24 via 10.10.10.2



	docker run -itd --name web --network LAN2 --ip 20.20.20.20 \
		--cap-add NET_ADMIN nginx:alpine
	docker exec web ip route add 10.10.10.0/24 via 20.20.20.2



	docker run -itd --name db --network LAN2 --ip 20.20.20.21 \
        	--cap-add NET_ADMIN redis:alpine
	docker exec db ip route add 10.10.10.0/24 via 20.20.20.2
}

function down() {
	docker rm -f router client1 client2 web db
	docker network rm LAN1 LAN2
}

function traffic() {
	stop_traffic 2>/dev/null

	docker exec -d client1 sh -c 'while true; do wget -qO- http://20.20.20.20 >/dev/null; sleep 3; done'
	docker exec -d client2 sh -c 'while true; do ping -c 2 20.20.20.21 >/dev/null; sleep 2; done'
}


function stop_traffic(){
	docker exec client1 pkill -f 'while true'
	docker exec client2 pkill -f  'while true'
}



case "$1" in
	up) up ;;
	down) down ;;
	start) traffic ;;
	stop) stop_traffic ;;
	*) echo "Folosire: $0 {up|down|start|stop}" ;;
esac

