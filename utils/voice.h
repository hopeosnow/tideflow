#pragma once

#include <QtMultimedia/QMediaDevices>
#include <vector>
#include <string>
using namespace std;
struct device
{
    string description;
    string id;
    bool isdefault ;
};
class voice
{
    public:
    static vector<device> get_devices();
    static bool set_device(string id);
    static bool set_volume(int volume);
    static string get_idefault_d();
    static bool is_output(string id);

};
