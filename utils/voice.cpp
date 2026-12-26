//
// Created by hopeos on 2026/12/26.
//
#include "voice.h"
#include<format>
#include <iostream>
#include <QDebug>
#include <vector>
#include <QtMultimedia/QAudioDevice>
#include <QtMultimedia/QMediaDevices>
using namespace std;
vector<device> voice::get_devices()
{
    vector<device> devices;
    //读取设备列表
    const auto devicelist = QMediaDevices::audioOutputs();
    //
    for (const QAudioDevice &it :devicelist)
    {
        if (it.mode() == QAudioDevice::Input)
        {
            continue;
        }
        device onedevice;
        onedevice.id = it.id().toStdString();
        onedevice.description = it.description().toStdString();
        if (it.isDefault()==true)
        {
            onedevice.isdefault=true;
        }
        else{onedevice.isdefault=false;}
        devices.push_back(onedevice);
    }
    return devices;
}
