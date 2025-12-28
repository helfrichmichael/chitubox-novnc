# Get and install Easy noVNC.
FROM golang:1.22.0-bookworm AS easy-novnc-build
WORKDIR /src
RUN go mod init build && \
    go get github.com/geek1011/easy-novnc@v1.1.0 && \
    go build -o /bin/easy-novnc github.com/geek1011/easy-novnc

# Get TigerVNC and Supervisor for isolating the container.
FROM debian:bookworm
RUN apt-get update -y && \
    apt-get install -y --no-install-recommends openbox tigervnc-standalone-server supervisor gosu && \
    rm -rf /var/lib/apt/lists && \
    mkdir -p /usr/share/desktop-directories

# Get all of the remaining dependencies for the OS, VNC, and CHITUBOX.
RUN apt-get update -y && \
    apt-get install -y --no-install-recommends lxterminal nano wget openssh-client rsync ca-certificates xdg-utils htop tar xzip gzip bzip2 zip unzip && \
    rm -rf /var/lib/apt/lists

RUN apt update && apt install -y --no-install-recommends --allow-unauthenticated \
        lxde gtk2-engines-murrine gtk2-engines-pixbuf gtk2-engines-murrine arc-theme \
        libgtk2.0-dev libwx-perl libxmu-dev libgl1-mesa-glx libgl1-mesa-dri  \
        xdg-utils locales locales-all pcmanfm jq curl git firefox-esr \
       '^libxcb.*-dev' libx11-xcb-dev libglu1-mesa-dev libxrender-dev libxi-dev libxkbcommon-dev libxkbcommon-x11-dev \
    && apt autoclean -y \
    && apt autoremove -y \
    && rm -rf /var/lib/apt/lists/*

# Install CHITUBOX
WORKDIR /chitubox

# Manually download the latest Linux release from https://www.chitubox.com/en/download/previous/chitubox-free
# Manually install and create the tar file: 
# ./CHITUBOX_Basic_linux_Installer_2.3.1
# tar cvzf CHITUBOX_Basic_linux_2.3.1.tar.gz /opt/CBD/CHITUBOX_Basic/
# cp CHITUBOX_Basic_linux_2.3.1.tar.gz ./same_folder_as_Dockerfile/
COPY CHITUBOX_Basic_linux_2.3.1.tar.gz /

RUN tar -xzf /CHITUBOX_Basic_linux_2.3.1.tar.gz -C / \
  && rm -f /CHITUBOX_Basic_linux_2.3.1.tar.gz \
  && rm -rf /var/lib/apt/lists/* \
  && apt-get autoclean \
  && deluser www-data \
  && groupadd -g 33 chitubox \
  && useradd -u 33 -g chitubox --create-home --home-dir /home/chitubox chitubox \
  && mkdir -p /chitubox \
  && mkdir -p /configs \
  && mkdir -p /prints/ \
  && chown -R chitubox:chitubox /chitubox/ /home/chitubox/ /prints/ /configs/ \
  && locale-gen en_US \
  && mkdir -p /configs/.local \
  && mkdir -p /configs/.config/ \
  && ln -s /configs/.local/ /home/chitubox/ \
  && ln -s /configs/.config/ /home/chitubox/ \
  && ln -s /prints/ /home/chitubox/ \
  && ln -s /prints/ /home/chitubox/Downloads

COPY --from=easy-novnc-build /bin/easy-novnc /usr/local/bin/
COPY menu.xml /etc/xdg/openbox/
COPY supervisord.conf /etc/

# HTTP Port
EXPOSE 8080

# VNC Port
EXPOSE 5900

VOLUME /configs/
VOLUME /prints/

# It's time! Let's get to work! We use /configs/ as a bindable volume for CHITUBOXs configurations. We use /prints/ to provide a location for STLs and GCODE files.
CMD ["bash", "-c", "mkdir -p /configs/.local/share/chitubox2_0; mkdir /configs/.config; chown -R chitubox:chitubox /home/chitubox/ /configs/ /dev/stdout && exec gosu chitubox supervisord"]
