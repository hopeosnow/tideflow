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
#include <QString>
#include<QRegularExpression>
#include<QDir>
#include<QObject>
#include <qqmlcontext.h>
#include"pro.h"
QVariantList pro_desktop::apps()const //这个const保证函数内不得修改成员变量，奇妙的知识增加了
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
    info.name=settings.value("Name").toString();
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
bool pro_desktop::scandir(){
    QDir dir("/usr/share/applications");//用qdir更方便，不知道哪个傻逼讲得

    if (!dir.exists()) return false;//判断是否存在
    const QFileInfoList files  = dir.entryInfoList(QStringList()<<"*.desktop", QDir::Files | QDir::Readable);
    for (const QFileInfo &file : files)
    {
        parsefile(file.absoluteFilePath());
    }
    return true;
}