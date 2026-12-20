#set( $symbol_pound = '#' )
#set( $symbol_dollar = '$' )
#set( $symbol_escape = '\' )
package ${package}.test;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.cache.Cache;
import org.springframework.cache.CacheManager;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.test.context.ActiveProfiles;

import java.util.UUID;
import java.util.concurrent.TimeUnit;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

@SpringBootTest
@ActiveProfiles("test")
class RedisCacheTest {

    record Employee(String employeeNumber, String title) {}

    @Test
    void cachesObjectsInRedisWithTimeToLive(@Autowired CacheManager cacheManager,
                                            @Autowired StringRedisTemplate redis,
                                            @Value("${symbol_dollar}{spring.cache.redis.key-prefix}") String keyPrefix) {
        Cache cache = cacheManager.getCache("employee");
        assertNotNull(cache);
        String key = UUID.randomUUID().toString();
        Employee employee = new Employee("10000001", "中级工程师");

        cache.put(key, employee);
        try {
            Cache.ValueWrapper cached = cache.get(key);
            assertNotNull(cached);
            assertEquals(employee, cached.get());

            String redisKey = keyPrefix + "employee::" + key;
            Long ttl = redis.getExpire(redisKey, TimeUnit.MILLISECONDS);
            assertTrue(ttl != null && ttl > 0, "缓存应写入 Redis 并设置过期时间，实际 TTL：" + ttl);
        } finally {
            cache.evict(key);
        }
    }
}
