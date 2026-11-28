//by hopeos
//tideflow DE project
//develop by   hopeos(a student)
//this project finished in my high-school period 2026
//build with love in Fuzhou 2026/11/22
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include<QUrl>
#include<QDebug>
#include<vector>
#include<fstream>
#include<filesystem>
#include<QSettings>
#include <QString>
#include<QRegularExpression>
#include<QDir>
#include<QObject>
#include <qqmlcontext.h>
#include"pro.h"
#include<icon.h>
int main(int argc, char *argv[])
{
    pro_desktop backend;
    QGuiApplication app(argc, argv);
    QQmlApplicationEngine engine;
    backend.scandir();//执行扫描
    QCoreApplication::setApplicationName("Tideflow launch");
    QCoreApplication::setApplicationVersion("1.0.0");
    QCoreApplication::setOrganizationName("Tideflow");
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,&app,[](){QCoreApplication::exit(-1);},Qt::QueuedConnection);
    engine.rootContext()->setContextProperty("backend",&backend);
    engine.addImageProvider("theme",new icon);
    engine.loadFromModule("Tideflow", "Main");

    return app.exec();
}