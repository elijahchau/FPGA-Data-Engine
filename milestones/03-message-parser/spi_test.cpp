#include <iostream>
#include <cstdint>
#include <fcntl.h>
#include <iomanip>
#include <unistd.h>
#include <sys/ioctl.h>
#include <linux/spi/spidev.h>

int main() {
    const char* device = "/dev/spidev0.0";

    int fd = open(device, O_RDWR);
    if (fd < 0) {
        perror("Cannot open SPI device");
        return 1;
    }

    uint8_t mode = SPI_MODE_0;
    uint8_t bits = 8;
    uint32_t speed = 100000;

    ioctl(fd, SPI_IOC_WR_MODE, &mode);
    ioctl(fd, SPI_IOC_WR_BITS_PER_WORD, &bits);
    ioctl(fd, SPI_IOC_WR_MAX_SPEED_HZ, &speed);

    const uint8_t valid_message[] = {0xA5, 0x01, 0x2A, 0x2B};
    const uint8_t invalid_message[] = {0xA5, 0x01, 0x2A, 0x00};

    spi_ioc_transfer transfer{};
    transfer.len = 1;
    transfer.speed_hz = speed;
    transfer.bits_per_word = bits;

    auto transfer_byte = [&](uint8_t tx_byte, uint8_t& rx_byte) {
        rx_byte = 0;
        transfer.tx_buf = reinterpret_cast<uintptr_t>(&tx_byte);
        transfer.rx_buf = reinterpret_cast<uintptr_t>(&rx_byte);
        return ioctl(fd, SPI_IOC_MESSAGE(1), &transfer) >= 0;
    };

    auto send_message = [&](const uint8_t* message, uint8_t& status) {
        uint8_t received_byte = 0;
        for (int i = 0; i < 4; ++i) {
            if (!transfer_byte(message[i], received_byte))
                return false;
        }
        return transfer_byte(0x00, status);
    };

    std::cout << "Sending 10 valid messages, then 10 invalid messages, in a loop...\n";
    while (true) {
        for (int i = 0; i < 10; ++i) {
            uint8_t status = 0;
            if (!send_message(valid_message, status)) {
                perror("SPI transfer failed");
                close(fd);
                return 1;
            }
            std::cout << "Valid message " << i + 1 << "/10 status: 0x"
                      << std::hex << static_cast<unsigned>(status) << std::dec << '\n';
            if (status != 0x01) {
                std::cerr << "Expected status 0x01 for valid message\n";
                close(fd);
                return 1;
            }
            usleep(100000);
        }

        for (int i = 0; i < 10; ++i) {
            uint8_t status = 0;
            if (!send_message(invalid_message, status)) {
                perror("SPI transfer failed");
                close(fd);
                return 1;
            }
            std::cout << "Invalid message " << i + 1 << "/10 status: 0x"
                      << std::hex << static_cast<unsigned>(status) << std::dec << '\n';
            if (status != 0x00) {
                std::cerr << "Expected status 0x00 for invalid message\n";
                close(fd);
                return 1;
            }
            usleep(100000);
        }
    }

    close(fd);
    return 0;
}
