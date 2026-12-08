#!/bin/bash -eux

# Build OpenSSL 1.0.2
apt-get update -qq
apt-get install -y -qq curl build-essential perl python2.7 python2.7-dev git libffi-dev faketime

curl -fsSLO https://www.openssl.org/source/old/1.0.2/openssl-1.0.2u.tar.gz
echo "ecd0c6ffb493dd06707d38b14bb4d8c2288bb7033735606569d8f90f89669d16  openssl-1.0.2u.tar.gz" | sha256sum -c -
tar xzf openssl-1.0.2u.tar.gz
cd openssl-1.0.2u
./config --prefix=/tmp/openssl --openssldir=/tmp/openssl shared
make && make install_sw
cd ..

export CFLAGS="-I/tmp/openssl/include"
export LDFLAGS="-L/tmp/openssl/lib -Wl,-rpath,/tmp/openssl/lib"
export LD_LIBRARY_PATH=/tmp/openssl/lib
export PATH=/tmp/openssl/bin:$PATH

# Setup Python 2.7
curl -O https://bootstrap.pypa.io/pip/2.7/get-pip.py
/usr/bin/python2.7 get-pip.py --user
/usr/bin/python2.7 -m pip install --user virtualenv
/usr/bin/python2.7 -m virtualenv /tmp/.venv
/tmp/.venv/bin/pip install tox coverage

# OpenSSL version
openssl version

# Tox - install with real clock so TLS to PyPI works
TOXENV=py27 /tmp/.venv/bin/tox -v --notest

# Run tests with clock set before test certificates expired
export TOX_TESTENV_PASSENV="LD_PRELOAD FAKETIME"
export LD_PRELOAD=/usr/lib/x86_64-linux-gnu/faketime/libfaketime.so.1
export FAKETIME="@2019-01-01 00:00:00"
TOXENV=py27 /tmp/.venv/bin/tox -v --skip-pkg-install -- -k "not test_set_default_verify_paths"
