# utils/CMakeLists.txt
set(UTILS_SOURCES
        voice.h
        voice.cpp

)

# 静态库目标
add_library(utils STATIC ${UTILS_SOURCES})

# 头文件搜索路径对外暴露（PUBLIC，依赖方也能 #include "utils/wifi.h"）
target_include_directories(utils PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}>
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/..>   # 方便用 #include "utils/wifi.h"
)

# C++ 标准随主工程统一
target_compile_features(utils PUBLIC cxx_std_20)

# Qt 相关依赖，按你 utils 实际用到的东西勾：
#   wifi       -> Qt6::Network
#   bluetooth  -> Qt6::Bluetooth
#   voice      -> Qt6::TextToSpeech / Qt6::Multimedia
target_link_libraries(utils PUBLIC
        Qt6::Core
        Qt6::Network
        Qt6::Bluetooth
        Qt6::Multimedia
)

# moc / uic / rcc
set_target_properties(utils PROPERTIES
        AUTOMOC ON
        AUTOUIC ON
        AUTORCC ON
        POSITION_INDEPENDENT_CODE ON
)

# 命名空间别名，用 Tideflow::utils 的方式引用更清晰
add_library(Tideflow::utils ALIAS utils)
