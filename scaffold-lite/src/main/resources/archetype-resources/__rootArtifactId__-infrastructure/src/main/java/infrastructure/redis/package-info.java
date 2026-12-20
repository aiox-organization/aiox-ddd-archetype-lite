#set( $symbol_pound = '#' )
#set( $symbol_dollar = '$' )
#set( $symbol_escape = '\' )
/**
 * Redis 访问实现，如基于 StringRedisTemplate 的计数、分布式锁、发布/订阅等。
 * 连接配置见 app 模块的 spring.data.redis，Spring Cache 配置见 app 模块的 config/RedisConfig。
 */
package ${package}.infrastructure.redis;