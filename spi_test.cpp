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

    uint8_t tx[] = {0xA5, 0x01, 0x2A, 0x01 ^ 0x2A};
    uint8_t rx[4] = {};

    spi_ioc_transfer transfer{};
    transfer.len = 1;
    transfer.speed_hz = speed;
    transfer.bits_per_word = bits;

    std::cout << "Sending message A5 01 2A 2B continuously...\n";
    while (true) {
        for (int i = 0; i < 4; ++i) {
            rx[i] = 0;
            transfer.tx_buf = reinterpret_cast<uintptr_t>(&tx[i]);
            transfer.rx_buf = reinterpret_cast<uintptr_t>(&rx[i]);

            if (ioctl(fd, SPI_IOC_MESSAGE(1), &transfer) < 0) {
                perror("SPI transfer failed");
                close(fd);
                return 1;
            }
        }

        std::cout << "Received bytes:";
        for (uint8_t byte : rx)
            std::cout << " 0x" << std::hex << std::uppercase
                      << static_cast<unsigned>(byte);
        std::cout << std::nouppercase << std::dec << '\n';
        usleep(100000);
    }

    close(fd);
    return 0;
}
