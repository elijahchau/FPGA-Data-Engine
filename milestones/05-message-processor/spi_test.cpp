#include <iostream>
#include <cstdint>
#include <fcntl.h>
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

    auto send_message = [&](uint8_t command, uint8_t value, uint8_t& status) {
        uint8_t ignored = 0;
        uint8_t checksum = command ^ value;
        const uint8_t bytes[] = {0xA5, command, value, checksum};
        for (uint8_t byte : bytes) {
            if (!transfer_byte(byte, ignored))
                return false;
        }
        return transfer_byte(0x00, status);
    };

    auto pop_message = [&](uint8_t& status) {
        uint8_t ignored = 0;
        return transfer_byte(0xF0, ignored) && transfer_byte(0x00, status);
    };

    auto read_result = [&](uint8_t& result) {
        uint8_t ignored = 0;
        return transfer_byte(0xF1, ignored) && transfer_byte(0x00, result);
    };

    const uint8_t commands[] = {0x01, 0x02, 0x03, 0x01};
    const uint8_t values[] = {0x10, 0x11, 0x20, 0xFF};
    const uint8_t expected[] = {0x11, 0x22, 0x7A, 0x00};

    std::cout << "Testing FIFO processing and result readback...\n";
    while (true) {
        uint8_t status = 0;
        uint8_t result = 0;

        for (int i = 0; i < 4; ++i) {
            if (!send_message(commands[i], values[i], status)) {
                perror("SPI transfer failed");
                close(fd);
                return 1;
            }
            if (status != 0x01) {
                std::cerr << "Message should enqueue with status 0x01\n";
                close(fd);
                return 1;
            }
        }

        if (!send_message(0x02, 0x40, status) || status != 0x02) {
            std::cerr << "Fifth message should be rejected as FIFO full\n";
            close(fd);
            return 1;
        }

        for (int i = 0; i < 4; ++i) {
            if (!pop_message(status) || status != 0x03) {
                std::cerr << "FIFO pop should return status 0x03\n";
                close(fd);
                return 1;
            }
            if (!read_result(result)) {
                perror("SPI transfer failed");
                close(fd);
                return 1;
            }
            std::cout << "Result " << i + 1 << ": 0x" << std::hex
                      << static_cast<unsigned>(result) << std::dec << '\n';
            if (result != expected[i]) {
                std::cerr << "Unexpected processed result\n";
                close(fd);
                return 1;
            }
        }

        if (!pop_message(status) || status != 0x04) {
            std::cerr << "Empty FIFO pop should return status 0x04\n";
            close(fd);
            return 1;
        }

        std::cout << "FIFO drained; repeating test.\n";
        usleep(100000);
    }

    close(fd);
    return 0;
}
