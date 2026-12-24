#include "appconfig.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QProcessEnvironment>
#include <QStringList>

namespace {
const char *kDefaultBaseUrl = "http://localhost:8200";
}

AppConfig::AppConfig()
{
    m_configFilePath = findConfigFile();
    m_configFileFound = QFileInfo::exists(m_configFilePath);

    QSettings settings(m_configFilePath, QSettings::IniFormat);
    m_baseUrl = settings.value("app/baseUrl", QString::fromLatin1(kDefaultBaseUrl)).toString().trimmed();
    if (m_baseUrl.isEmpty()) {
        m_baseUrl = QString::fromLatin1(kDefaultBaseUrl);
    }
    m_useMock = settings.value("app/useMock", false).toBool();

    // Локальный файл переопределений (git-ignored) имеет приоритет.
    const QString localPath = m_configFilePath + ".local";
    if (QFileInfo::exists(localPath)) {
        QSettings local(localPath, QSettings::IniFormat);
        m_baseUrl = local.value("app/baseUrl", m_baseUrl).toString().trimmed();
        m_useMock = local.value("app/useMock", m_useMock).toBool();
    }
}

AppConfig::~AppConfig() = default;

const AppConfig &AppConfig::instance()
{
    static const AppConfig config;
    return config;
}

QString AppConfig::findConfigFile()
{
    QStringList candidates;

    const QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    if (env.contains("HOBBY_TRACKER_CONFIG")) {
        candidates << env.value("HOBBY_TRACKER_CONFIG");
    }

    const QString appDir = QCoreApplication::applicationDirPath();
    candidates << appDir + "/config.ini";
    candidates << appDir + "/../config.ini";
    candidates << appDir + "/../../config.ini";
    candidates << QDir::currentPath() + "/config.ini";

    for (const QString &candidate : candidates) {
        if (QFileInfo::exists(candidate)) {
            return QDir::cleanPath(candidate);
        }
    }

    return QDir::cleanPath(appDir + "/config.ini");
}
