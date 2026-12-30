"""Russian texts of the add-on, merged into the device's own LANG_RU.qm (a small .qm reader and writer)."""
import struct

MAGIC = bytes.fromhex("3cb86418caef9c95cd211cbf60a1bddd")
HASHES, MESSAGES = 0x42, 0x69

RU = {}


def add(context, pairs):
    for source, text in pairs.items():
        RU[(context, source)] = text


add('AirEvalution', {
    'Temp Low': 'Низкая',
    'Temp Slightly low': 'Чуть ниже нормы',
    'Temp Slightly high': 'Чуть выше нормы',
    'Temp High': 'Высокая',
    'Neutral': 'Комфортно',
    'Excellent': 'Отлично',
    'Good': 'Хорошо',
    'Good US': 'Хорошо',
    'Moderate': 'Приемлемо',
    'Slightly unhealthy': 'Вредно для чувствительных',
    'Unhealthy': 'Вредно',
    'Very unhealthy': 'Очень вредно',
    'eu_fair': 'Неплохо',
    'eu_moderate': 'Средне',
    'eu_poor': 'Плохо',
    'eu_very_poor': 'Очень плохо',
    'eu_extremely_poor': 'Крайне плохо',
    'Noise Low': 'Тихо',
    'Noise Moderate': 'Умеренно',
    'Noise High': 'Шумно',
    'Very high': 'Очень высокий',
})

add('Global', {
    'RH': 'Влажн.',
    'Temp': 'Темп.',
})
add('TempRHTable', {
    'RH': 'Влажн.',
    'Temp': 'Темп.',
})
add('SettingMenu', {
    'Over Limit': 'Уведомление о превышении',
    'PM Sensor': 'Датчик пыли',
})
add('GlobalController', {
    'PM Sensor': 'Датчик пыли',
    'Phone': 'Телефон',
})

add('VolumeAdjustPage', {
    'Alert duration': 'Длительность сигнала о превышении',
    '5 s': '5 с',
    '10 s': '10 с',
    '30 s': '30 с',
    '10 min': '10 мин',
})
add('QuietRow', {'Quiet hours': 'Тихие часы', 'Off': 'Выкл'})
add('QuietPage', {'Quiet hours': 'Тихие часы'})
add('VolumeAdjustPage', {'Quiet hours': 'Тихие часы'})
# 4.5.6_0181's own quiet period goes by the same name as ours does elsewhere
add('OverLimitList', {'Non-sound Period': 'Тихие часы'})
add('OverLimitPage', {'Non-sound Period': 'Тихие часы'})
# and its title of the over-limit page lacks a letter
add('OverLimitList', {'Triggered Alert': 'Уведомление о превышении'})
add('OverLimitPage', {'Triggered Alert': 'Уведомление о превышении'})
add('ScreenPage', {
    'Minimum brightness (auto)': 'Минимальная яркость (в авторежиме)',
    'Main screens': 'Главные экраны', 'Auto-Brightness': 'Автояркость',
})
add('BatteryPage', {
    'Battery': 'Батарея',
    'Percent inside icon': 'Процент внутри значка',
    'Show Battery Precentage': 'Показать процент заряда батареи', 'Charge limit': 'Предел заряда',
    'experiment': 'эксперимент',
    'Charges to 80 % and holds it, charges again from 75 %.': 'Заряжает до 80 % и держит, снова заряжает с 75 %.',
    'Factory setting: charges to 100 %, then only tops up.': 'Заводская настройка: заряжает до 100 %, потом только подзаряжает.',
    'The battery lasts longer this way.': 'Так батарея служит дольше.',
    'A battery kept full ages faster.': 'Всегда полная батарея стареет быстрее.',
    'Running on battery': 'Работает от батареи', 'Charging to 80 %': 'Заряжается до 80 %', 'Charging': 'Заряжается',
    'Charged · on cable': 'Заряжена · от кабеля',
    'Not charging · on cable': 'Не заряжается · от кабеля',
})
add('PMSensor', {
    'PM Sensor': 'Датчик пыли',
    'Switch off on schedule': 'Отключать по времени',
    'How often to measure': 'Как часто измерять',
    'Default': 'По умолчанию',
    '5 min each half hour': '5 мин в полчаса',
    '5 min each hour': '5 мин в час',
    'Measures all the time': 'Измеряет постоянно',
    'Between measurements the last numbers stay.\nThe night switch-off still applies': 'Между замерами видны последние цифры.\nНочное отключение действует и здесь',
})
add('AirDatasCard', {
    'Carbon dioxide CO2': 'Углекислый газ CO2',
    'Dust PM2.5': 'Пыль PM2.5',
    'Dust PM10': 'Пыль PM10',
    'Temperature': 'Температура',
    'Humidity': 'Влажность',
    'Organic vapours eTVOC': 'Летучие вещества eTVOC',
    'Noise': 'Шум',
})
add('AirDataSmallCard', {
    'Humid.': 'Влажн.',
    'Temp.': 'Темп.',
    'index': 'индекс',
})

add('MainScreensPage', {
    'Main screens': 'Главные экраны', 'First screen': 'Первый экран', 'Second screen': 'Второй экран',
    'Changing screens': 'Смена экранов', 'By time': 'По времени', 'By clap': 'По хлопку', 'On': 'Вкл.', 'Off': 'Выкл.',
    'Default': 'По умолчанию',
    'Large names': 'Крупные названия', 'Three big rows': 'Три крупные строки',
    'One big and two small': 'Крупный и два малых', 'Six tiles': 'Шесть плиток', 'Cards': 'Карточки',
})
add('SecondScreenPage', {
    'On the cards': 'Что на карточках',
    'Up to three under the weather, four to six instead of it': 'До трёх — под погодой, 4–6 — вместо неё',
    'UV outdoors': 'УФ на улице', 'AQI outdoors': 'AQI на улице', 'Temperature at home': 'Температура дома',
    'Humidity outdoors': 'Влажность на улице', 'PM2.5 outdoors': 'PM2.5 на улице',
    'Humidity at home': 'Влажность дома', 'Noise': 'Шум',
})
add('MainPage', {'Firmware update available': 'Новая прошивка'}) # the factory text does not fit its banner
for page in ('MainScreensPage', 'FirstScreenPage', 'Carousel'):
    add(page, {'Weather station': 'Метеостанция'})
for page in ('MainScreensPage', 'SecondScreenPage', 'Carousel'):
    add(page, {'Forecast': 'Прогноз'})
add('NightDialPage', {'Remove': 'Убрать'})
add('SecondScreenPage', {'Live weather behind': 'Живая погода на фоне', 'Forecast': 'Прогноз', 'By hours': 'По часам',
                         'By days': 'По дням', 'Table': 'Таблицей'})
add('FirstScreenPage', {'Graph for 12 hours': 'График за 12 часов'})
add('Station', {
    'home temperature': 'температура дома', 'humidity': 'влажность', 'dust PM2.5': 'пыль PM2.5', 'dust PM10': 'пыль PM10',
    'noise, dB': 'шум, дБ', 'home': 'дома', 'noise': 'шум', 'outside': 'на улице', '%1, 12 hours': '%1 за 12 ч',
    'Temp.': 'Темп.', 'Humidity': 'Влажность', 'Noise': 'Шум', 'Mon': 'ПН', 'Tue': 'ВТ', 'Wed': 'СР', 'Thu': 'ЧТ',
    'Fri': 'ПТ', 'Sat': 'СБ', 'Sun': 'ВС',
})
add('DayBars', {
    'Today': 'Сегодня', 'No forecast yet': 'Прогноза пока нет', 'Sun': 'вс', 'Mon': 'пн', 'Tue': 'вт', 'Wed': 'ср',
    'Thu': 'чт', 'Fri': 'пт', 'Sat': 'сб',
})
add('StationGraph', {'No history yet': 'Пока нет истории', 'min %1': 'мин %1', 'max %1': 'макс %1'})
add('StationPage', {
    'Weather station': 'Метеостанция', 'Temperature': 'Температура', 'Humidity': 'Влажность', 'Noise': 'Шум',
    'Graph for 12 hours': 'График за 12 часов',
    'On the right: one to four, in the order you tap': 'Справа: от одного до четырёх, по порядку нажатия',
})
add('SwapPage', {
    'Changing screens': 'Смена экранов', 'Do not change': 'Не менять', 'By time': 'По времени', 'By clap': 'По хлопку',
    'Change to': 'На что менять',
    'Sensitivity and test': 'Чуткость и проверка',
    'Low': 'Низкая', 'Medium': 'Средняя', 'High': 'Высокая', 'Wake a dark screen': 'Будить погасший экран',
    'Two claps change the screen. Sound is not recorded; claps are not heard while the radio or a ring plays.':
        'Экран меняется по ДВУМ хлопкам. Звук не записывается; пока играет радио или звонок, экран по хлопку не меняется.',
    'Second screen': 'Второй экран', 'Standard saver': 'Обычная заставка', 'Night saver': 'Ночная заставка',
    'Preview': 'Предварительный просмотр', 'First screen time': 'Время первого экрана',
    'Second screen time': 'Время второго экрана', 'Screen saver time': 'Время заставки',
    'Pause after a touch': 'Пауза после касания',
    'Only the main screen changes. Settings, alarms and the over-limit window are not interrupted':
        'Меняется только главный экран. Настройки, будильник и окно о превышении не прерываются',
    '5 seconds': '5 секунд', '10 seconds': '10 секунд', '15 seconds': '15 секунд', '20 seconds': '20 секунд',
    '25 seconds': '25 секунд', '30 seconds': '30 секунд', '45 seconds': '45 секунд', '1 minute': '1 минута',
    '2 minutes': '2 минуты', '5 minutes': '5 минут',
})
add('Clock', {'Clock': 'Часы'})
add('FirstScreenPage', {
    'Clock': 'Часы',
    'Choose up to seven. Tap one on the screen itself to make it big':
        'Выберите не больше семи. Крупное меняется касанием на самом экране',
    'Tap a place to choose a reading': 'Нажмите на место, чтобы выбрать показание',
    'What to show in place %1': 'Что на месте %1', 'in place %1': 'на месте %1',
    'Temperature': 'Температура', 'Humidity': 'Влажность', 'Noise': 'Шум',
})
add('SecondLower', {
    'UV': 'УФ', 'UV outdoors': 'УФ на улице', 'AQI outdoors': 'AQI на улице', 'Home %1': 'Дома, %1',
    'Humid. out': 'Влажн. ул.', 'Humidity outdoors': 'Влажн. на улице', 'PM2.5 out': 'PM2.5 ул.',
    'PM2.5 outdoors': 'PM2.5 на улице', 'No-Driving': 'Нельзя ехать', 'None': 'Нет', 'Now': 'Сейчас', 'Today': 'Сегодня', 'No forecast yet': 'Прогноза пока нет',
})
add('NightSaverPage', {
    'Night saver': 'Ночная заставка', 'Turn on at night': 'Включать ночью', 'Show at night': 'Показывать',
    'Night clock: dashboard': 'Ночная панель', 'Night clock: dial': 'Ночной циферблат',
    'Flip clock': 'Перекидные часы', 'Flip clock with readings': 'Перекидные с показаниями',
    'What to show at night': 'Что показывать ночью',
    'Analog clock': 'Стрелочные часы',
    'Screen off wins: from %1 to %2 the screen is dark (\"Off at night\").':
        'Выключение экрана главнее: с %1 до %2 экран погашен («Выключать ночью»).',
    'On power the screen goes dark %1 min after the last touch.': 'От сети экран гаснет через %1 мин без касаний.',
    'On battery the screen goes dark %1 min after the last touch.': 'От батареи экран гаснет через %1 мин без касаний.',
})
add('SaversPage', {
    'Screen saver': 'Экранная заставка', 'Standard saver': 'Обычная заставка', 'Night saver': 'Ночная заставка',
    'Never': 'Никогда', 'After %1 min': 'Через %1 мин', 'Off': 'Выкл.',
})
add('NightAnalog', {'outside': 'улица', 'PM2.5 out': 'PM2.5 ул.'})
add('NightDialPage', {
    'Night clock: dial': 'Ночной циферблат', 'Hands': 'Стрелки', 'Dauphine': 'Дофин', 'Thin': 'Тонкие',
    'Skeleton': 'Скелет', 'Capsules': 'Капсулы', 'What to show': 'Что показывать', 'Empty': 'Пусто', 'Date': 'Дата',
    'Temperature': 'Температура', 'Humidity': 'Влажность', 'Noise': 'Шум', 'Outdoor temperature': 'Температура на улице',
    'AQI outdoors': 'AQI на улице', 'Humidity outdoors': 'Влажность на улице', 'PM2.5 outdoors': 'PM2.5 на улице',
})
add('LightAdjustPage', {'Minimum brightness (auto)': 'Минимальная яркость (в авторежиме)'})
add('UpdateWarning', {
    'Add-ons are installed': 'Стоят доработки',
    'After the firmware update they will stop working.\n\nThey can be brought back once the new version is supported.':
        'После обновления прошивки они перестанут работать.\n\nВернуть их можно, когда появится поддержка новой версии.',
    'Do not update': 'Не обновлять',
    'Update anyway': 'Всё равно обновить',
})
add('QTimerSchedule', {'From': 'С'})  # the factory text is a Latin C

add("ScreenAutoOffPage", {"Screen Auto-Off": "Автоотключение экрана", "Power Adaptor": "От сети",
                          "Battery": "От батареи", "During the Night": "Выключать ночью"})
add('DeveloperPage', {
    'Use Http': 'Использовать HTTP',
    'Server type': 'Тип сервера',
    'Production server': 'Основной сервер',
    'Test server': 'Тестовый сервер',
    'Server settings': 'Настройки сервера',
    'Mi Home info': 'Данные Mi Home',
    'Adbd Debugging': 'Отладка по ADB',
    'Charging switch': 'Переключатель зарядки',
    ' connected': ' подключён',
    ' not connected': ' не подключён',
    'Enter Test Mode & Reboot': 'Тестовый режим и перезагрузка',
    'Enable Wifi Debug Mode': 'Отладка по Wi-Fi',
    'Product Type': 'Тип устройства',
    'Qingping (Defalut)': 'Qingping (по умолчанию)',
})

add('CheckUpdate', {'New version available: ': 'Доступна новая версия: '})
add('ResetSensorsPage', {'Other sensors do not need to be reset.': 'Остальные датчики сбрасывать не нужно.'})
add('Market', {
    'Dollar': 'Доллар', 'Euro': 'Евро', 'Yuan': 'Юань', 'Key rate': 'Ставка ЦБ', 'MOEX index': 'МосБиржа',
    'Sber': 'Сбер', 'Gazprom': 'Газпром', 'Lukoil': 'Лукойл', 'Yandex': 'Яндекс', 'T-Bank': 'Т-Банк',
    'Rosneft': 'Роснефть', 'Gold, g': 'Золото, г', 'Bitcoin $': 'Биткоин $', 'Ether $': 'Эфир $',
})
add('ThirdMqttPage', {
    'Rates and quotes': 'Курсы и котировки', 'Your own cloud': 'Своё облако',
    'Get prices from the Bank of Russia, the Moscow Exchange and CoinGecko. Off: no outside requests':
        'Получать цены у Банка России, Мосбиржи и CoinGecko. Выключено: сторонних запросов нет',
})
add('MainScreensPage', {'Rates and quotes': 'Курсы и котировки'})
add('SecondLower', {'Rates and quotes are switched off in \"Privacy\"': 'Курсы выключены в «Приватности»'})
add('SecondScreenPage', {
    'Rates and quotes': 'Курсы и котировки',
    'First switch on \"Rates and quotes\" in \"Privacy\"': 'Сначала включите «Курсы и котировки» в «Приватности»',
})
add('ThirdMqttPage', {
    'Internet radio': 'Интернет-радио',
    'Broadcasts come from the stations, their list from Radio Browser. Off: no outside requests':
        'Эфир идёт от самих станций, их список из Radio Browser. Выключено: сторонних запросов нет',
})
add('RadioIsland', {'Volume': 'Громкость'})
add('AddonButton', {'Check add-ons': 'Проверить доработки'})
add('AddonUpdatePage', {
    'Add-ons': 'Доработки', 'Not for your firmware': 'Не подходит к вашей прошивке',
    "The file is damaged or not the author's": 'Файл повреждён или чужой',
    'Put the device on the charger': 'Поставьте прибор на зарядку',
    'Not enough memory, restart the device': 'Мало памяти, перезагрузите прибор',
})
VIEWS = {'Default': 'По умолчанию', 'Large names': 'Крупные названия', 'Three big rows': 'Три крупные строки',
         'One big and two small': 'Крупный и два малых', 'Six tiles': 'Шесть плиток'}
add('Carousel', dict(VIEWS, **{'Cards': 'Карточки', 'Rates and quotes': 'Курсы и котировки',
                              'Set up': 'Настроить'}))
add('Carousel', {'Analog clock': 'Стрелочные часы', 'Flip clock with readings': 'Перекидные часы с показаниями',
                 'Flip clock': 'Перекидные часы', 'Night clock: dashboard': 'Ночная панель',
                 'Night clock: dial': 'Ночной циферблат'})
add('Carousel', {'HTC Home forecast': 'Прогноз HTC Home'})
add('MainScreensPage', {'HTC Home forecast': 'Прогноз HTC Home'})
add('HtcView', {'Clear': 'Ясно', 'Partly cloudy': 'Переменная облачность', 'Cloudy': 'Облачно', 'Rain': 'Дождь',
                'Snow': 'Снег', 'Sleet': 'Мокрый снег', 'Fog': 'Туман', 'Windy': 'Ветрено', 'Today': 'Сегодня',
                'Tomorrow': 'Завтра', 'max %1': 'макс %1', 'min %1': 'мин %1', 'No forecast yet': 'Прогноза пока нет',
                'Thunderstorm': 'Гроза', 'Haze': 'Дымка', 'Dust': 'Пыль'})
add('MainScreensPage', {'Calendar screen': 'Экран с календарём'})
add('SwipePage', {'Swiping': 'Листание свайпом', 'Swipe up and down': 'Свайп вверх и вниз',
                  'On a main screen, swipe up or down to see all its looks and pick one':
                      'На главном экране проведите вверх или вниз: откроются все его виды, нажмите нужный'})
add('FirstScreenPage', dict(VIEWS, **{'First screen': 'Первый экран'}))
add('SecondScreenPage', {'Second screen': 'Второй экран'})
add('MainScreensPage', {'Swiping': 'Листание свайпом'})
add('RadioSettingsPage', {
    'Radio settings': 'Настройки радио', 'On and off by three claps': 'Включать ТРЕМЯ хлопками',
    'Next station by two claps': 'Переключать ДВУМЯ хлопками',
    'Sensitivity and test': 'Чуткость и проверка', 'Low': 'Низкая', 'Medium': 'Средняя', 'High': 'Высокая',
    'Three claps turn on the last station while the screen is lit, three more turn it off, also through the music. Two claps while it plays: the next of your favourites; the music itself may sound like two claps and change the station. In the quiet hours claps do not turn it on. Sound is not recorded.':
        'ТРИ хлопка включают последнюю станцию, если экран горит, ещё ТРИ выключают её, даже сквозь музыку. ДВА хлопка, пока играет радио, включают следующую станцию из избранного. Они могут сработать и от самой музыки, тогда станция переключится. В тихие часы хлопки радио не включают. Звук не записывается.',
})
add('ClapPage', {
    'Clap 2 or 3 times': 'Хлопните 2 или 3 раза', 'Clap three times': 'Хлопните ТРИ раза', 'three claps': 'ТРИ хлопка',
    'Sensitivity and test': 'Чуткость и проверка', 'Low (noisy room)': 'Низкая (шумная комната)',
    'Medium': 'Средняя', 'High (quiet claps)': 'Высокая (хлопать тихо)', 'Heard!': 'Услышал!',
    'Clap twice': 'Хлопните ДВА раза', 'two claps': 'ДВА хлопка', 'listening…': 'слушаю…',
    'The radio is playing': 'Играет радио', 'claps are not heard': 'хлопки не распознаются',
})
add('CountdownPage', {
    'Timer': 'Таймер', 'h': 'ч', 'min': 'мин', '%1 min': '%1 мин', '%1 h %2 min': '%1 ч %2 мин', 'Cancel': 'Отмена',
    'Start': 'Старт', 'When it ends': 'По окончании', 'Radio off': 'Выключить радио', 'Quick start': 'Быстрый запуск',
    'Recent': 'Недавние', 'Paused': 'Пауза', 'Pause': 'Пауза', 'Resume': 'Дальше',
    'Only switch the radio off': 'Только выключить радио', 'Ringtone': 'Звонок',
})
add('CountdownDone', {'Timer for %1': 'Таймер на %1', 'Repeat': 'Повторить', 'Stop': 'Стоп'})
add('RadioPage', {
    'Radio': 'Радио', 'Stations': 'Станции', 'Volume': 'Громкость',
    'Favourites': 'Избранное', 'All': 'Все', 'Local': 'Местные', 'Filter': 'Фильтр', 'Genre': 'Жанр', 'First': 'Сначала',
    'Change': 'Изменить', 'Show': 'Показать', 'Show: %1': 'Показать: %1', 'Nothing found': 'Ничего не нашлось',
    'Remove': 'Убрать', 'All stations': 'Каталог', 'Loading the list...': 'Загружаю список…',
    'The list did not load. Tap to retry': 'Список не загрузился. Нажмите, чтобы повторить',
    'Empty. Mark stations with the star in "All"': 'Пусто. Отметьте станции звёздочкой в «Каталоге»',
})
add('Radio', {
    'Local': 'Местные', 'Pop': 'Поп', 'Rock': 'Рок', 'News': 'Новости', 'Retro': 'Ретро', 'Dance': 'Танцы',
    'Calm': 'Спокойная', 'Chanson': 'Шансон', 'Jazz': 'Джаз', 'Popular': 'Популярные', 'By likes': 'По лайкам',
    'By name': 'По алфавиту', 'All genres': 'Все жанры',
    'Stopped': 'Не играет', 'On air': 'В эфире', 'Connecting...': 'Подключаюсь…',
    'The station does not answer': 'Станция не отвечает',
})
# the factory's own mistranslations on the "Privacy" page and beside it
add('ThirdMqttPage', {
    'Pirvate Cloud': 'Приватность', 'Private Cloud Setting': 'Настройка своего облака',
    'Private MQTT Setting': 'Настройка своего облака', 'Refresh Connection': 'Обновить подключение',
    'Disable': 'Выключено', 'Disconnect': 'Не подключено', 'Connected': 'Подключено',
    'Report RealTime Data': 'Отправить показания сейчас',
})
add('PairedPage', {' not installed?': ' не установлено?'})
add('UnpairedPage', {' not installed?': ' не установлено?'})
add('CalibCO2Page', {'On': 'Включена'})
add('AutomationPage', {'智家': 'Умный дом'})
add('TVOC', {
    'Reset tVOC': 'Сброс tVOC',
    'Are you sure you want to reset the tVOC sensor?': 'Сбросить датчик tVOC?',
})
add('TVOCWarning', {'The tVOC sensor is initializing, please connect to power.': 'Датчик tVOC прогревается, подключите питание.'})
add('TVOCAboutPage', {'* Reference to China Standard GB/T 18883-2002 and German Guide Values for Indoor Air.': '* По китайскому стандарту GB/T 18883-2002 и немецким нормам воздуха в помещениях.'})
add('TVOCInitialization', {
    'tVOC Initialization': 'Прогрев tVOC',
    'The tVOC sensor automatically starts an initialization process after turned on or reset.': 'После включения или сброса датчик tVOC сам начинает прогрев.',
    'Initialization Time': 'Время прогрева',
    'First time turned-on': 'Первое включение',
    '240 minutes': '240 минут',
    'According to the duration from turned-off to turned-on, the initialization time are different:': 'Время прогрева зависит от того, сколько прибор был выключен:',
    'After Turned-Off': 'Был выключен',
    'Less than 1 hour': 'Меньше часа',
    '30 seconds': '30 секунд',
    '1 ~ 12 hours': '1–12 часов',
    '90 seconds': '90 секунд',
    '12 ~ 48 hours': '12–48 часов',
    '6 minutes': '6 минут',
    '48 ~ 7 days': '2–7 дней',
    '12 minutes': '12 минут',
    'More than 7 days': 'Больше 7 дней',
})
add('TempRHAboutPage', {
    'Temperature low. Time to turn on heating devices.': 'Холодно. Пора включить обогрев.',
    'Temperature high. Time to turn on air conditioners.': 'Жарко. Пора включить кондиционер.',
    'Very dry. Time to turn on humidifiers.': 'Очень сухо. Пора включить увлажнитель.',
    'Very wet. Time to turn on dehumidifiers.': 'Очень влажно. Пора включить осушитель.',
    'Temperature slightly high. Wet. Time to turn on air conditioners and humidifiers.': 'Тепловато и сухо. Пора включить кондиционер и увлажнитель.',
    'Temperature slightly high. Time to turn on air conditioners.': 'Тепловато. Пора включить кондиционер.',
    'Wet. Temperature slightly high. Time to turn on dehumidifiers and air conditioners.': 'Влажно и тепловато. Пора включить осушитель и кондиционер.',
    'Dry. Time to turn on humidifiers.': 'Сухо. Пора включить увлажнитель.',
    'Suitable temperature and humidity.': 'Комфортные температура и влажность.',
    'Wet. Time to turn on dehumidifiers.': 'Влажно. Пора включить осушитель.',
    'Temperature slightly low. Slightly dry.': 'Прохладно и суховато.',
    'Temperature slightly low.': 'Прохладно.',
    'Wet. Temperature slightly low.': 'Влажно и прохладно.',
    'Slightly dry.': 'Суховато.',
    'Optimum temperature and humidity. Please keep it up.': 'Отличные температура и влажность. Так держать.',
    'Slightly wet.': 'Чуть влажно.',
})
add('TestMode', {
    'Test Mode': 'Тестовый режим',
    'Touch Test': 'Проверка экрана',
    'Audio Test': 'Проверка звука',
    '米家信息': 'Данные Mi Home',
    '触摸屏幕测试': 'Проверка сенсора',
    'Play Ringtones': 'Проиграть мелодии',
    'Record and play': 'Записать и проиграть',
})

add("AirOffsetData", {" only supports ": ": допустимо "})
add("QmlUtils", {" only supports ": ": допустимо "})


def elf_hash(data):
    h = 0
    for c in data:
        h = ((h << 4) + c) & 0xFFFFFFFF
        g = h & 0xF0000000
        if g:
            h ^= g >> 24
        h &= ~g & 0xFFFFFFFF
    return h or 1


def parse(blob):
    """-> (list of (tag, payload) sections, list of messages as dicts tag -> bytes)."""
    assert blob[:16] == MAGIC, "not a .qm file"
    sections, pos = [], 16
    while pos < len(blob):
        tag, size = struct.unpack_from(">BI", blob, pos)
        sections.append((tag, blob[pos + 5:pos + 5 + size]))
        pos += 5 + size
    body = dict(sections)[MESSAGES]
    messages, pos, current = [], 0, []
    while pos < len(body):
        tag = body[pos]
        pos += 1
        if tag == 1:
            messages.append(current)
            current = []
            continue
        size = struct.unpack_from(">I", body, pos)[0]
        pos += 4
        real = 0 if size == 0xFFFFFFFF else size
        current.append((tag, None if size == 0xFFFFFFFF else body[pos:pos + real]))
        pos += real
    return sections, messages


def field(message, tag):
    return next((v for t, v in message if t == tag), None)


def write(sections, messages):
    body, table = bytearray(), []
    for message in messages:
        table.append((elf_hash((field(message, 6) or b"") + (field(message, 8) or b"")), len(body)))
        for tag, value in message:
            body.append(tag)
            if value is None:
                body += struct.pack(">I", 0xFFFFFFFF)
            else:
                body += struct.pack(">I", len(value)) + value
        body.append(1)
    hashes = b"".join(struct.pack(">II", *row) for row in sorted(table))
    out = bytearray(MAGIC)
    for tag, payload in sections:
        payload = hashes if tag == HASHES else bytes(body) if tag == MESSAGES else payload
        out += struct.pack(">BI", tag, len(payload)) + payload
    return bytes(out)


def merge(blob, extra=RU):
    """The factory translation with our texts replacing or added. Returns (qm bytes, replaced, added)."""
    sections, messages = parse(blob)
    todo = dict(extra)
    replaced = 0
    for i, message in enumerate(messages):
        key = ((field(message, 7) or b"").decode("utf-8"), (field(message, 6) or b"").decode("utf-8"))
        if key in todo:
            text = todo.pop(key).encode("utf-16-be")
            messages[i] = [(t, text if t == 3 else v) for t, v in message]
            replaced += 1
    for (context, source), text in todo.items():
        messages.append([(3, text.encode("utf-16-be")), (8, b""), (6, source.encode("utf-8")),
                         (7, context.encode("utf-8"))])
    return write(sections, messages), replaced, len(todo)

