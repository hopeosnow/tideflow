//
// Created by hopeos on 2026/11/28.
//
#pragma once
#include <QQuickImageProvider>
#include <QIcon>
#include <QPixmap>
#include <QFileInfo>
class icon :  public QQuickImageProvider
{
public:
    icon() : QQuickImageProvider(QQuickImageProvider::Pixmap){};
    QPixmap requestPixmap(const QString& id,QSize *size,const QSize &requested)override//为啥添加重写，告诉编译器检查签名，防止重写的不是一个函数
    {
        QString name = id.section('?',0,0);
        QIcon icon;
        if (name.startsWith('/'))
        {
            icon = QIcon(name);
        }
        else
        {
            icon = QIcon::fromTheme(name);
            if (icon.isNull())
            {
                icon = QIcon::fromTheme("application-x-executable");
            }
        }
        const int s = requested.isValid() ? qBound(16,requested.width(),512) :64;
        QPixmap p = icon.pixmap(s,s);
        if (size) *size = p.size();
        return p;
    };
};