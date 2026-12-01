package com.quickbite.hr;

import java.math.BigDecimal;
import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface EmployeeRepository extends JpaRepository<Employee, Long> {

    List<Employee> findByDepartmentOrderByFullNameAsc(String department);

    @Query("SELECT COALESCE(SUM(e.salary), 0) FROM Employee e WHERE e.department = :department")
    BigDecimal totalSalaryByDepartment(@Param("department") String department);
}
