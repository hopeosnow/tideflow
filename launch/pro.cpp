//
// Created by hopeos on 2026/11/28.
//#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include<QUrl>
#include<QDebug>
#include<vector>
#include<fstream>
#include<filesystem>
#include<QSettings>
#include<QProcess>
#include <QString>
#include<QRegularExpression>
#include<QDir>
#include<QObject>
#include <qqmlcontext.h>
#include"pro.h"
#include<QSet>
#include <iostream>

bool pro_desktop::launch(int index)const{
    if (index >= applist.size())//边界检查,>=是为了检查0-size-1的位置，
    {
        return false;
    }
    try
    {
        app_info it = pro_desktop::applist.at(index);
        QStringList parts = QProcess::splitCommand(it.exec);
        if (parts.isEmpty())return false;
        QString program = parts.takeFirst();
        QProcess::startDetached(program,parts);

        return true;
    }
    catch (std::exception &e)
    {
        std::cerr << e.what();
        return false;
    }

};
///转译内部数据类型呈递给qml
QVariantList pro_desktop::apps()const //这个const保证函数内不得修改成员变量，奇妙的知识增加了(见你好,cpp，const那一章有介绍)
    {
    QVariantList list;
    list.reserve(applist.size());//动态申请内存，性能优化，sbai教的，删了也能跑
    for (const app_info &info : applist)
    {
        list.append(QVariantMap{
            {"name",info.name},
                {"exec",info.exec},
            {"icon",info.icon},
            {"keywords",info.keywords},
            {"terminal",info.terminal},
            {"comment",info.comment},
            {"categories",info.categories},
        });

    }
    return list;
    }
//实现处理读取并解析deksktop
bool pro_desktop::parsefile(const QString &filepath)
{
    QSettings settings(filepath,QSettings::IniFormat);
    app_info info;

    if (settings.status()!=QSettings::NoError)return false;//检查状态
    if (settings.value("Desktop Entry/NoDisplay",false).toBool())
    {
        return false;
    }

    settings.beginGroup("Desktop Entry");
    //解析各项字段，因为desktop是ini文件（ai教的）
    if (settings.value("Name[zh_CN]").toString().isEmpty())
    {
        info.name=settings.value("Name").toString();
    }
    else
    {
        info.name=settings.value("Name[zh_CN]").toString();
    }

    info.exec=settings.value("Exec").toString();
    if (info.name.isEmpty() || info.exec.isEmpty()) return false;//空值检查
    info.exec.remove(QRegularExpression(R"(\s*%[fFuUdDnNickvm])"));
    info.icon=settings.value("Icon").toString();
    info.keywords=settings.value("Keywords").toString();
    info.terminal=settings.value("Terminal").toBool();
    info.comment=settings.value("Comment").toString();
    info.categories=settings.value("Categories").toString();
    settings.endGroup();
    applist.push_back(info);
    return true;//正常退出


}
//扫描目录
bool pro_desktop::scandir(){
    const QStringList roots = {
        QDir::homePath() + "/.local/share/applications",
        "/usr/local/share/applications",
            "/usr/share/applications",
    };
    QSet<QString> dirset;
    for (const QString &dirname : roots)
    {
        QDir dir(dirname);
        if (!dir.exists(dirname)) continue;
        const QFileInfoList files =
            dir.entryInfoList({"*.desktop"}, QDir::Files | QDir::Readable);
        for (const QFileInfo &file : files)
        {
            if (dirset.contains(file.fileName())) continue;
            dirset.insert(file.fileName());
            parsefile(file.absoluteFilePath());
        }
    }
    return true;
}