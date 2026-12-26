#pragma once

#include <QObject>
#include <QSocketNotifier>
#include <QtQml/qqmlregistration.h>
#include <cerrno>
#include <fcntl.h>
#include <libinput.h>
#include <libudev.h>
#include <unistd.h>

// Swipes with three or more fingers, read from the touchpad beside the compositor, which keeps
// them to itself. Only touchpads can be opened, see 70-liminal-touchpad.rules; without one this
// stays silent, and the notch still opens by click and key.
class Fingers : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit Fingers(QObject *parent = nullptr) : QObject(parent), m_udev(udev_new()) {
        m_input = libinput_udev_create_context(&files, nullptr, m_udev);
        if (!m_input)
            return;
        libinput_log_set_handler(m_input, [](libinput *, libinput_log_priority, const char *, va_list) {});
        if (libinput_udev_assign_seat(m_input, "seat0") != 0)
            return;
        auto *watch = new QSocketNotifier(libinput_get_fd(m_input), QSocketNotifier::Read, this);
        connect(watch, &QSocketNotifier::activated, this, &Fingers::read);
        read();
    }
    ~Fingers() override {
        if (m_input)
            libinput_unref(m_input);
        udev_unref(m_udev);
    }

signals:
    void began(int fingers);
    void moved(double sideways, double down, double seconds);
    void ended(bool cancelled, double seconds);

private:
    void read() {
        libinput_dispatch(m_input);
        while (libinput_event *event = libinput_get_event(m_input)) {
            const auto type = libinput_event_get_type(event);
            if (type == LIBINPUT_EVENT_DEVICE_ADDED) {
                auto *device = libinput_event_get_device(event);
                if (!libinput_device_has_capability(device, LIBINPUT_DEVICE_CAP_GESTURE))
                    libinput_device_config_send_events_set_mode(device, LIBINPUT_CONFIG_SEND_EVENTS_DISABLED);
            } else if (type == LIBINPUT_EVENT_GESTURE_SWIPE_BEGIN || type == LIBINPUT_EVENT_GESTURE_SWIPE_UPDATE
                       || type == LIBINPUT_EVENT_GESTURE_SWIPE_END) {
                auto *swipe = libinput_event_get_gesture_event(event);
                const double seconds = libinput_event_gesture_get_time_usec(swipe) / 1e6;
                if (type == LIBINPUT_EVENT_GESTURE_SWIPE_BEGIN)
                    emit began(libinput_event_gesture_get_finger_count(swipe));
                else if (type == LIBINPUT_EVENT_GESTURE_SWIPE_UPDATE)
                    emit moved(libinput_event_gesture_get_dx(swipe), libinput_event_gesture_get_dy(swipe), seconds);
                else
                    emit ended(libinput_event_gesture_get_cancelled(swipe), seconds);
            }
            libinput_event_destroy(event);
        }
    }
    static inline const libinput_interface files = {
        .open_restricted = [](const char *path, int flags, void *) {
            const int file = open(path, flags | O_CLOEXEC);
            return file < 0 ? -errno : file;
        },
        .close_restricted = [](int file, void *) { close(file); },
    };
    udev *m_udev;
    libinput *m_input = nullptr;
};
