#ifndef APPCONFIG_H
#define APPCONFIG_H

#include <QString>
#include <QSettings>

// Загружает общие настройки приложения из файла config.ini.
//
// Файл конфигурации ищется в следующем порядке:
//   1) переменная окружения HOBBY_TRACKER_CONFIG;
//   2) config.ini рядом с исполняемым файлом;
//   3) на уровень выше (каталог build);
//   4) на два уровня выше (корень проекта);
//   5) текущий рабочий каталог.
//
// Если файл не найден, используются значения по умолчанию.
class AppConfig
{
public:
    static const AppConfig &instance();

    QString baseUrl() const { return m_baseUrl; }
    bool useMock() const { return m_useMock; }
    QString configFilePath() const { return m_configFilePath; }
    bool configFileFound() const { return m_configFileFound; }

    static QString findConfigFile();

private:
    AppConfig();
    ~AppConfig();

    QString m_configFilePath;
    bool m_configFileFound = false;
    QString m_baseUrl;
    bool m_useMock = false;
};

#endif
