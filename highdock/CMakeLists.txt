qt_add_executable(tideflow-highdock main.cpp)

qt_add_qml_module(tideflow-highdock
        URI TideflowHighDock
        VERSION 1.0
        QML_FILES Main.qml
)

target_link_libraries(tideflow-highdock PRIVATE
        Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2
        Tideflow::utils
)