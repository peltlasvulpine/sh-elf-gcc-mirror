# giteapc: version=1
# giteapc: depends=Lephenixnoir/sh-elf-binutils

PREFIX ?= $(GITEAPC_PREFIX)
VERSION = 10.2.0

-include giteapc-config.make

configure:
	@ ./configure.sh $(VERSION) "$(PREFIX)"

build:
	@ ./build.sh

install:
	@ ./install.sh "$(PREFIX)"

uninstall:
	@ ./uninstall.sh "$(PREFIX)"

.PHONY: configure build install uninstall
