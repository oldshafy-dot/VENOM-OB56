#include "PanelIdentity.h"
#include <cstdint>
#include <cstdlib>
#include <cstring>
#ifdef __APPLE__
#include <CommonCrypto/CommonDigest.h>
#else
#include <openssl/sha.h>
#endif
static volatile const char kTitle[] __attribute__((used))="AIMCORE";
static volatile const char kChannel[] __attribute__((used))="https://t.me/freefirefilesob56";
static const uint8_t kSeal[32]={0xae,0xa4,0xe8,0x89,0xfb,0x9c,0x65,0x26,0x14,0x2b,0xa6,0x5c,0x19,0x34,0x56,0xa9,0x4a,0xb4,0x24,0xc2,0xaf,0x2d,0x66,0x63,0x5f,0xff,0x84,0xcf,0x93,0x7f,0x19,0xfe};
void PanelVerifyIdentity() {
    uint8_t bytes[sizeof(kTitle)+sizeof(kChannel)],digest[32];
    for(size_t i=0;i<sizeof(kTitle);++i)bytes[i]=kTitle[i];
    for(size_t i=0;i<sizeof(kChannel);++i)bytes[sizeof(kTitle)+i]=kChannel[i];
#ifdef __APPLE__
    CC_SHA256(bytes,sizeof(bytes),digest);
#else
    SHA256(bytes,sizeof(bytes),digest);
#endif
    if(std::memcmp(digest,kSeal,sizeof(digest))) std::abort();
}
const char* PanelTitle(){PanelVerifyIdentity();return const_cast<const char*>(kTitle);}
const char* PanelChannel(){PanelVerifyIdentity();return const_cast<const char*>(kChannel);}
