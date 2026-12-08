#include <cstddef>
#include <cstdio>

#include "mylib/mylib.h"

int main() {
    if (sizeof(void*) != static_cast<std::size_t>(EXPECT_PTR_SIZE)) {
        std::printf("unexpected pointer size: %zu, expected %d\n", sizeof(void*), EXPECT_PTR_SIZE);
        return 1;
    }
    if (mylib::add(2, 3) != 5) {
        std::printf("mylib::add(2, 3) returned wrong value\n");
        return 1;
    }
    std::printf("ok\n");
    return 0;
}
