#ifndef LOGINWINDOW_H
#define LOGINWINDOW_H

#include "apimanager.h"


#include <QNetworkAccessManager> 
#include <QNetworkRequest>
#include <QNetworkReply> 
#include <QUrl> 


#include <QJsonObject> 
#include <QJsonDocument>

#include <QWidget>
#include <QLineEdit>    
#include <QPushButton>
#include <QLabel>      
#include <QVBoxLayout> 

class MainWindow;

class LoginWindow: public QWidget {
    Q_OBJECT;
public:
    explicit LoginWindow(ApiManager *api, QWidget *parent = nullptr);
    void resetFields();

signals:
    void loginSuccessful(); 
    void *registerRequested(); 

private:
    QLineEdit *loginInput;
    QLineEdit *passwordInput;
    QLabel *errorLabel;
    ApiManager *apiManager;
};

#endif // LOGINWINDOW_H
