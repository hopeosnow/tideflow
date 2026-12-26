//
// Created by hopeos on 2026/12/13.
// hydronos DE project tideflow
// built with love in fuzhou hopeos
//
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include<QUrl>
#include<QDebug>
#include<fstream>
#include <QString>
#include<QDir>
#include<QObject>
#include <utils/voice.h>
#include <QDebug>
#include<format>
#include<iostream>
using namespace std;
int main(int argc, char *argv[])
{

    QGuiApplication app(argc, argv);
    QQmlApplicationEngine engine;
    QCoreApplication::setApplicationName("Tideflow highdock");
    QCoreApplication::setApplicationVersion("1.0.0");
    QCoreApplication::setOrganizationName("Tideflow");
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,&app,[](){QCoreApplication::exit(-1);},Qt::QueuedConnection);
    engine.loadFromModule("TideflowHighDock", "Main");

    return app.exec();
}