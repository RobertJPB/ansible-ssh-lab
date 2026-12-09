FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# Servidor SSH, sudo y Python (Ansible necesita Python en el nodo administrado)
RUN apt-get update \
    && apt-get install -y openssh-server sudo python3 \
    && mkdir -p /run/sshd /srv/www \
    && rm -rf /var/lib/apt/lists/*

# Usuario ansible con clave ansible y sudo sin contraseña
RUN useradd -m -s /bin/bash ansible \
    && echo "ansible:ansible" | chpasswd \
    && echo "ansible ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/ansible \
    && chmod 440 /etc/sudoers.d/ansible

# Permitir autenticación por contraseña en SSH
RUN sed -i 's/^#\?PasswordAuthentication .*/PasswordAuthentication yes/' /etc/ssh/sshd_config

# Puerto HTTP de la página de estado. Render define PORT al desplegar.
# APP_VERSION la pasa GitHub Actions (commit SHA) al construir la imagen.
ARG APP_VERSION=local
ENV PORT=8080 \
    APP_VERSION=${APP_VERSION}

EXPOSE 22 8080

# Arranca sshd (para Ansible) y una página de estado HTTP en $PORT
# (necesaria para desplegar la imagen como Web Service en Render).
CMD ["/bin/sh", "-c", "/usr/sbin/sshd && printf '<!DOCTYPE html><html lang=\"es\"><head><meta charset=\"utf-8\"><title>ansible-ssh-lab</title></head><body><h1>ansible-ssh-lab</h1><p>Servidor Ubuntu 24.04 con SSH listo para Ansible.</p><p>Host: %s</p><p>Version: %s</p><p>ITLA - Robert Plaza (2024-2174)</p></body></html>' \"$(hostname)\" \"${APP_VERSION:-local}\" > /srv/www/index.html && exec python3 -m http.server \"$PORT\" --directory /srv/www"]
