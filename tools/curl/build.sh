#!/bin/sh
# Builds a static ARM curl with mbedTLS for the Kindle 4 (run inside muslcc/x86_64:arm-linux-musleabi).
set -e
apk add --no-cache make curl perl python3 >/dev/null
cd /work
MBED=3.6.2
CURLV=8.11.1
[ -f mbedtls-$MBED.tar.bz2 ] || curl -sSLf -o mbedtls-$MBED.tar.bz2 https://github.com/Mbed-TLS/mbedtls/releases/download/mbedtls-$MBED/mbedtls-$MBED.tar.bz2
[ -f curl-$CURLV.tar.xz ] || curl -sSLf -o curl-$CURLV.tar.xz https://curl.se/download/curl-$CURLV.tar.xz
[ -f cacert.pem ] || curl -sSLf -o cacert.pem https://curl.se/ca/cacert.pem
rm -rf mbedtls-$MBED curl-$CURLV prefix
tar xjf mbedtls-$MBED.tar.bz2
tar xJf curl-$CURLV.tar.xz
mkdir -p prefix
(cd mbedtls-$MBED && make -j8 CC=gcc AR=gcc-ar lib >/dev/null && make DESTDIR=/work/prefix install >/dev/null)
cd curl-$CURLV
./configure --host=arm-linux-musleabi CC=gcc --disable-shared --enable-static \
  --with-mbedtls=/work/prefix --without-libpsl --without-zlib --without-brotli --without-zstd \
  --without-nghttp2 --without-libidn2 --disable-ldap --disable-rtsp --disable-dict --disable-telnet \
  --disable-tftp --disable-pop3 --disable-imap --disable-smtp --disable-gopher --disable-mqtt \
  --disable-manual --disable-docs --disable-ntlm --disable-threaded-resolver \
  --with-ca-bundle=/mnt/us/extensions/dashboard/bin/cacert.pem LDFLAGS="-static -no-pie -L/work/prefix/lib" CPPFLAGS="-I/work/prefix/include" >/dev/null
make -j8 LDFLAGS="-all-static -no-pie -L/work/prefix/lib" >/dev/null
strip src/curl
cp src/curl /work/curl
ls -la /work/curl
/work/curl --version 2>/dev/null || true
