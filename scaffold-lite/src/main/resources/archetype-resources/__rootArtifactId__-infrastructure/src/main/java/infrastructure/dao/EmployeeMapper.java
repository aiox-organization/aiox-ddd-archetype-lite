package ${package}.infrastructure.dao;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface EmployeeMapper {

    String findTitleByEmployeeNumber(@Param("employeeNumber") String employeeNumber);
}
