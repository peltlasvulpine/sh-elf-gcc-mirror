# giteapc: version=1

binutils_version=2.35.1
gcc_version=10.2.0

configure:
	@ ./configure.sh $(binutils_version) $(gcc_version)

build:
	@ ./build.sh $(binutils_version) $(gcc_version)

install:
	@ ./install.sh $(CURDIR)

uninstall:
	@ ./uninstall.sh $(CURDIR)

.PHONY: configure build install uninstall
