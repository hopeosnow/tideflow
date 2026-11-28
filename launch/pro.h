//
// Created by hopeos on 2026/11/28.
//

#pragma once
#include <QObject>
#include <QVariantList>
#include <QString>
#include <vector>
struct app_info
{
    QString name;
    QString exec;
    QString icon;
    QString keywords;
    QString categories;
    bool terminal = false;
    QString comment;

};

class pro_desktop:public QObject{
    Q_OBJECT
    Q_PROPERTY(QVariantList apps READ apps CONSTANT)
    public:
    explicit pro_desktop(QObject *parent = nullptr):QObject(parent){};
    QVariantList apps() const;

    bool parsefile(const QString &filepath);
    bool scandir();
    std::vector<app_info> applist;
    std::vector<std::string> filelist;



};



