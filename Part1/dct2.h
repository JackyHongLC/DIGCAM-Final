const int32_t p0 = int16_t(RS1) * int16_t(RS2);
const int32_t p1 = int16_t(RS1 >> 16) * int16_t(RS2 >> 16);
WRITE_RD(sext32(uint32_t(p0) + uint32_t(p1)));
