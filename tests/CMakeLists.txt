add_executable(test_mylib test_mylib.cpp)
target_link_libraries(test_mylib PRIVATE mylib)
target_compile_definitions(test_mylib PRIVATE EXPECT_PTR_SIZE=${EXPECT_PTR_SIZE})

add_test(NAME mylib.add COMMAND test_mylib)
