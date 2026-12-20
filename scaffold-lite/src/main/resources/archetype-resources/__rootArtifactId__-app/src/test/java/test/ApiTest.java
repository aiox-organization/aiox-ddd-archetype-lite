package ${package}.test;

import ${package}.infrastructure.dao.EmployeeMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;

import static org.junit.jupiter.api.Assertions.assertEquals;

@SpringBootTest
@ActiveProfiles("test")
class ApiTest {

    @Test
    void readsEmployeeFromMysql(@Autowired EmployeeMapper employees) {
        assertEquals("中级工程师", employees.findTitleByEmployeeNumber("10000001"));
    }
}
