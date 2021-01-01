# giteapc: version=1
# giteapc: depends=Lephenixnoir/sh-elf-binutils

VERSION=10.2.0

configure:
	@ ./configure.sh $(VERSION)

build:
	@ ./build.sh

install:
	@ ./install.sh "$(GITEAPC_PREFIX)"

uninstall:
	@ ./uninstall.sh "$(GITEAPC_PREFIX)"

.PHONY: configure build install uninstall
