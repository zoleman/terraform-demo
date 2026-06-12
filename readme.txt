Docker Compose and Architectures
Nginx loadbalancer and reverse proxy entry point (1 Nginx) + file server
1-2 type of servers running at least one of them should have a database (postgresql prefered)
Loadbalancing happens between servers and reverse proxying happens between the servers.
Backend logic isn't prio, one endpoint is enough.
Pay special attention to how you Dockerize your servers. Use multy stage building if it makes sense.
Pay attention that most frontend solutions don't need to be Dockerized they have to be built.
During the demo showcase how you would enter a container to check processes.
[optional] Use Docker Compose to set specific DNS servers for your servers. 1.1.1.1 - 1.1.1.3
[optional] You can optionally include a bastion host instance which is also accessible. (Normally in a Docker only setup you don't need it, but it's a fun practice.)
[optional] In a scripts direcotory you can write, pre-written bash scripts to run inside of your docker containers. They can for example accept an argument that says which container to access.
[optional] Database containers should use dedicated Docker Volumes for persistant storage.
[optional] Dockerize an automation that runs in a container on the same Docker Network as your infrastructure and it runs a database backup script in a separate Docker Volume. This container shouldn't have any internet access.The point is that we try to run scripts in a container environment.
[optional] If you could finish the previous task, write another Dockerized script that accesses the Docker Volume and prints or creates a log for outstanding value that makes sense in the data context (like largest of something etc). This container shouldn't have any internet access. The point is that we try to run scripts in a container environment.