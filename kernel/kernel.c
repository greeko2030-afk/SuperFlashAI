#include <stdint.h>

static void outb(uint16_t port, uint8_t value) {
    __asm__ volatile("outb %0, %1" : : "a"(value), "Nd"(port));
}

static uint8_t inb(uint16_t port) {
    uint8_t value;
    __asm__ volatile("inb %1, %0" : "=a"(value) : "Nd"(port));
    return value;
}

static void serial_putc(char c) {
    while (!(inb(0x3F8 + 5) & 0x20)) { }
    outb(0x3F8, (uint8_t)c);
}

void kernel_main(void) {
    volatile uint16_t *vga = (uint16_t *)0xB8000;
    const char *msg = "Superflash kernel OK";

    for (int i = 0; msg[i]; i++) {
        vga[i] = (uint16_t)(0x0F00 | msg[i]);
        serial_putc(msg[i]);
    }
    serial_putc('\n');
}
