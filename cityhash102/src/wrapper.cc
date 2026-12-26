#include <city.h>

extern "C" uint64_t clickhouse_cityhash64(const char *data, size_t len) {
  return CityHash_v1_0_2::CityHash64(data, len);
}
