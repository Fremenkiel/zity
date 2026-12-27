#include <city.h>

extern "C" uint64_t clickhouse_cityhash64(const char *data, size_t len) {
  return CityHash_v1_0_2::CityHash64(data, len);
}

extern "C" CityHash_v1_0_2::uint128 clickhouse_cityhash128(const char *data, size_t len) {
  return CityHash_v1_0_2::CityHash128(data, len);
}
