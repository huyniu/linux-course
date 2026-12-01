package com.quickbite.hr;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.math.BigDecimal;
import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;

// Integration test chay voi PostgreSQL that (tren GitLab CI la service postgres:14-alpine)
@SpringBootTest
class EmployeeRepositoryIntegrationTests {

    @Autowired
    private EmployeeRepository employeeRepository;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @BeforeEach
    void cleanTable() {
        employeeRepository.deleteAll();
    }

    @Test
    void connectsToPostgreSql() {
        String version = jdbcTemplate.queryForObject("SELECT version()", String.class);
        System.out.println("Ket noi thanh cong: " + version);
        assertEquals(true, version.startsWith("PostgreSQL"));
    }

    @Test
    void findsEmployeesByDepartmentSortedByName() {
        employeeRepository.save(new Employee("Tran Thi B", "IT", new BigDecimal("20000000")));
        employeeRepository.save(new Employee("Nguyen Van A", "IT", new BigDecimal("18000000")));
        employeeRepository.save(new Employee("Le Van C", "HR", new BigDecimal("15000000")));

        List<Employee> it = employeeRepository.findByDepartmentOrderByFullNameAsc("IT");

        assertEquals(2, it.size());
        assertEquals("Nguyen Van A", it.get(0).getFullName());
        assertEquals("Tran Thi B", it.get(1).getFullName());
    }

    @Test
    void sumsSalaryByDepartment() {
        employeeRepository.save(new Employee("Nguyen Van A", "IT", new BigDecimal("18000000")));
        employeeRepository.save(new Employee("Tran Thi B", "IT", new BigDecimal("20000000")));

        assertEquals(0, new BigDecimal("38000000").compareTo(employeeRepository.totalSalaryByDepartment("IT")));
        assertEquals(0, BigDecimal.ZERO.compareTo(employeeRepository.totalSalaryByDepartment("SALES")));
    }
}
