# Управление слоем DDS и витрин данных

## Настройка окружения
Создайте и активируйте виртуальное окружение
```bash
python -m venv venv
source venv/Scripts/activate
```

Установите требуемые библиотеки и зависимости
```bash
pip install dbt-core dbt-clickhouse
dbt deps
```


Создайте профиль подключения к БД Clickhouse в файле `profiles.yml` в корне проекта
```yml
clickhouse_project:
  target: dev
  outputs:
    dev:
      type: clickhouse
      host: <IP адрес хоста>
      port: 8123
      user: <Логин пользователя clickhouse>
      password: <Пароль пользователя clickhouse>
      schema: dds 
      driver: http
      threads: 8
```


## Требования к источникам
В базе данных должна присутствовать таблица `ods.openaq_data`. Описание таблицы можно найти в файле [models/sources.yml](models/sources.yml)


## Материализация
Для первичной материализации витрин использовать команду
```bash
dbt run --full-refresh
```

Для периодической (для постановки в регламент)
```bash
dbt run
```
