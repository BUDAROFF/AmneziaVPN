if ! which apt-get > /dev/null 2>&1; then echo "amneziawg kernel module: apt-get not found, keeping current implementation"; exit 0; fi;\
. /etc/os-release;\
export DEBIAN_FRONTEND=noninteractive;\
KERNEL_HEADERS="linux-headers-$(uname -r)";\
KERNEL_HEADERS_META="linux-headers-$(uname -r | sed -E 's/^[0-9][^-]*-([0-9]+-)?//')";\
sudo apt-get -yq update > /dev/null;\
if apt-cache policy "$KERNEL_HEADERS_META" | grep -q "Candidate: [0-9]"; then \
  sudo apt-get -yq install "$KERNEL_HEADERS_META" > /dev/null && echo "amneziawg kernel module: $KERNEL_HEADERS_META installed, module will be rebuilt for new kernels";\
else echo "amneziawg kernel module: $KERNEL_HEADERS_META not available, module will not be rebuilt for new kernels"; fi;\
if lsmod | grep -q "^amneziawg "; then echo "amneziawg kernel module already loaded"; exit 0; fi;\
if ! apt-cache policy "$KERNEL_HEADERS" | grep -q "Candidate: [0-9]"; then echo "amneziawg kernel module: $KERNEL_HEADERS not available, keeping userspace implementation"; exit 0; fi;\
if [ "$ID" = "ubuntu" ]; then \
  AWG_PPA_DISTRIBUTION="$VERSION_CODENAME";\
  sudo apt-get -yq install software-properties-common "$KERNEL_HEADERS" && sudo timeout 90 add-apt-repository -y ppa:amnezia/ppa;\
elif [ "$ID" = "debian" ]; then \
  AWG_PPA_DISTRIBUTION="focal";\
  sudo apt-get -yq install gnupg2 "$KERNEL_HEADERS" && \
  AWG_GNUPGHOME=$(mktemp -d) && \
  sudo timeout 60 gpg --homedir "$AWG_GNUPGHOME" --keyserver hkps://keyserver.ubuntu.com --recv-keys 57290828 && \
  sudo mkdir -p /etc/apt/keyrings && \
  sudo gpg --homedir "$AWG_GNUPGHOME" --export 57290828 | sudo tee /etc/apt/keyrings/amneziawg.gpg > /dev/null && \
  echo "deb [signed-by=/etc/apt/keyrings/amneziawg.gpg] https://ppa.launchpadcontent.net/amnezia/ppa/ubuntu focal main" | sudo tee /etc/apt/sources.list.d/amneziawg.list > /dev/null;\
else echo "amneziawg kernel module: $ID is not supported, keeping userspace implementation"; exit 0; fi;\
sudo apt-get -yq -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 update > /dev/null;\
if ! apt-cache policy amneziawg | grep -q "Candidate: [0-9]"; then \
  sudo rm -f /etc/apt/sources.list.d/amneziawg.list;\
  echo "amneziawg kernel module: Amnezia repository (launchpad.net) is unreachable from this server";\
  echo "AWG_REPO_UNREACHABLE $AWG_PPA_DISTRIBUTION $(dpkg --print-architecture)";\
  exit 0;\
fi;\
sudo apt-get -yq install amneziawg;\
if sudo modprobe amneziawg; then echo amneziawg | sudo tee /etc/modules-load.d/amneziawg.conf > /dev/null; echo "amneziawg kernel module installed"; else echo "amneziawg kernel module: install failed, keeping userspace implementation"; fi
