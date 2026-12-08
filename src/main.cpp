#include <cstddef>
#include <cstdio>

#include "mylib/mylib.h"

int main() {
    std::printf("mylib::add(20, 22) = %d\n", mylib::add(20, 22));
    std::printf("sizeof(void*) = %zu\n", sizeof(void*));
    return 0;
}
