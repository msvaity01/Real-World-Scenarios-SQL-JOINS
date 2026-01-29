/* SQL Joins - Intermediate Level */

--1. List all employees along with their contact information.
--   - Tables: HumanResources.Employee /e, Person.Person /p
select 
    e.BusinessEntityID,
    p.FirstName,
    p.LastName
from HumanResources.Employee e
inner join Person.Person p 
	on e.BusinessEntityID = p.BusinessEntityID;
go

--2. Retrieve the total number of products in each product category.
--   - Tables: Production.Product /p, Production.ProductCategory /pc, Production.ProductSubcategory /psc
select
	psc.Name as CatName,
	COUNT(p.productID) as CatCount
from Production.[Product] as p
inner join Production.ProductSubcategory as psc
	on p.ProductSubcategoryID = psc.ProductSubcategoryID
inner join Production.ProductCategory as pc
	on pc.ProductCategoryID = pc.ProductCategoryID
group by pc.ProductCategoryID, pc.Name
order by CatCount desc;
go

--3. Find the top 5 selling products by quantity.
--   - Tables: Sales.SalesOrderDetail /sod, Production.Product /p
select TOP 5
    p.Name as ProductName,
    SUM(sod.OrderQty) as TotalQuantitySold
from Sales.SalesOrderDetail sod
inner join Production.[Product] p 
	on sod.ProductID = p.ProductID
group by p.ProductID, p.Name
order by SUM(sod.OrderQty) desc;
go

--4. List all employees along with their respective departments.
--   - Tables: HumanResources.Employee /e, Person.Person /p, HumanResources.EmployeeDepartmentHistory /edh, HumanResources.Department /d
select distinct
    p.FirstName + ' ' + ISNULL(p.MiddleName + ' ', '') + p.LastName as EmployeeName,
    e.BusinessEntityID,
    d.Name AS DepartmentName,
    edh.StartDate
from HumanResources.Employee e
inner join Person.Person p 
	on e.BusinessEntityID = p.BusinessEntityID 
inner join HumanResources.EmployeeDepartmentHistory edh 
	on e.BusinessEntityID = edh.BusinessEntityID 
inner join HumanResources.Department d 
	on edh.DepartmentID = d.DepartmentID 
where edh.EndDate IS NULL  -- Current department assignments only
order by EmployeeName asc;
go

--5. Retrieve the top 3 best-selling products in each product category.
--   - Tables: Sales.SalesOrderDetail /sod, Production.Product /p, Production.ProductSubcategory /psc, Production.ProductCategory /pc
with ProdSales as(
	select 
		pc.Name as ProdCatName,
		p.Name as ProductName,
		SUM(sod.OrderQty) as TotalQuantity,
		ROW_NUMBER() over(
			partition by pc.ProductCategoryID 
			order by SUM(sod.OrderQty) desc
			) as rn
	from sales.SalesOrderDetail as sod
	inner join Production.[Product] as p
		on sod.ProductID = p.ProductID
	inner join Production.ProductSubcategory as psc
		on p.ProductSubcategoryID = psc.ProductSubcategoryID
	inner join Production.ProductCategory as pc
		on psc.ProductCategoryID = pc.ProductCategoryID
	group by pc.ProductCategoryID, pc.Name, p.Name
) 
select 
	ProdCatName, 
	ProductName, 
	TotalQuantity
from ProdSales
where rn <= 3
order by ProdCatName, TotalQuantity desc;
go

--6. Find the total sales amount for each year.
--   - Table: Sales.SalesOrderHeader
select 
	YEAR(OrderDate) as YearOfSale,
	SUM(TotalDue) as TotalSalesAmt
from Sales.SalesOrderHeader
group by YEAR(OrderDate)
order by YearOfSale desc;
go

--7. Retrieve the top 5 customers who made the largest single purchase.
--   - Tables: Sales.Customer /c, Person.Person /p, Sales.SalesOrderHeader /soh

/* by Windows function */
with CustomerMaxOrders as (
    select
        c.CustomerID,
        p.FirstName + ' ' + isnull(p.MiddleName + ' ', '') + p.LastName as CustomerName,
        soh.TotalDue,
        soh.OrderDate,
        ROW_NUMBER() over (partition by c.CustomerID order by soh.TotalDue desc) as rn
    from Sales.Customer as c
    inner join Person.Person as p 
		on c.PersonID = p.BusinessEntityID
    inner join Sales.SalesOrderHeader as soh 
		on c.CustomerID = soh.CustomerID
)
select top 5
    CustomerName,
    CustomerID,
    TotalDue as LargestSinglePurchase,
    OrderDate
from CustomerMaxOrders
where rn = 1
order by TotalDue desc;

--8. List all products along with their current list price and standard cost.
--   - Table: Production.Product /p
select
	[Name] as ProductName,
	ListPrice as CurrentListPrice,
	StandardCost as StandardCost
from Production.[Product]
Order by ProductName;

--9. Find the total number of products sold in each year.
--   - Tables: Sales.SalesOrderHeader /soh, Sales.SalesOrderDetail /sod
select
	YEAR(soh.OrderDate) as SoldYear,
	COUNT(DISTINCT(sod.ProductID)) as TotalProductSold
from Sales.SalesOrderHeader as soh
inner join Sales.SalesOrderDetail as sod
	on soh.SalesOrderID = sod.SalesOrderID
where soh.OrderDate is not null
group by YEAR(soh.OrderDate)	-- Only non-aggregate columns here!
order by SoldYear;
go

--10. List all employees who have changed departments along with their department history.
--    - Tables: HumanResources.Employee /e, Person.Person /p, HumanResources.EmployeeDepartmentHistory /edh, HumanResources.Department /d
select
	e.BusinessEntityID,
	p.FirstName + ' ' + ISNULL(p.MiddleName +' ' ,'' ) + p.LastName as EmployeeName,
	d.Name as Department,
	edh.StartDate,
	edh.EndDate
from HumanResources.Employee  as e
inner join Person.Person as p
	on e.BusinessEntityID = p.BusinessEntityID
inner join HumanResources.EmployeeDepartmentHistory as edh
	on p.BusinessEntityID = edh.BusinessEntityID
inner join HumanResources.Department as d
	on edh.DepartmentID = d.DepartmentID
where p.BusinessEntityID in (
		select 
			BusinessEntityID
		from HumanResources.EmployeeDepartmentHistory
		group by BusinessEntityID
		having count(distinct DepartmentID) > 1
)
order by EmployeeName, edh.StartDate;
go

--11. List all products along with their total sales revenue.
--    - Tables: Production.Product /p,  Sales.SalesOrderDetail sod/
select
	p.ProductID,
	p.Name as ProductName,
	sum(sod.LineTotal) as TotalSales
from Production.Product as p
left join Sales.SalesOrderDetail as sod
	on p.ProductID = sod.ProductID
group by p.ProductID, p.Name
order by [Name] asc;
go

--12. List all products with their respective categories and subcategories.
--    - Tables: Production.Product /p, Production.ProductSubcategory /psc, Production.ProductCategory /pc
select
	p.ProductID,
	p.[Name] as ProductName,
	pc.[Name] as ProductCategory,
	psc.[Name] as ProductSubCategory
from Production.[Product] as p
left join Production.ProductSubcategory psc
	on p.ProductSubcategoryID = psc.ProductSubcategoryID
left join Production.ProductCategory as pc
	on pc.ProductCategoryID = psc.ProductCategoryID
group by 
	p.ProductID, p.[Name], pc.[Name], psc.[Name]
order by ProductID desc;

--13. List the top 3 employees with the highest total sales.
--    - Tables: HumanResources.Employee /e, Person.Person /p, Sales.SalesOrderHeader /soh
select TOP 3
    p.firstname + ' ' + ISNULL(p.middlename + ' ', '') + p.lastname as employeename,
    e.businessentityid,
    SUM(soh.totaldue) as total_sales
from humanresources.employee e
inner join person.person p 
	on e.businessentityid = p.businessentityid
inner join sales.salesorderheader soh 
	on e.businessentityid = soh.salespersonid
group by e.businessentityid, p.firstname, p.middlename, p.lastname
order by SUM(soh.TotalDue) desc;
go

--14. List all employees who have not been assigned to any department.
--    - Tables: HumanResources.Employee /e, Person.Person /p, HumanResources.EmployeeDepartmentHistory /edh
-- Check: Are there ANY employees without department history
select 
	COUNT(*) as employee_with_department
from humanresources.employee e
left join humanresources.employeedepartmenthistory edh 
    on e.businessentityid = edh.businessentityid
where edh.businessentityid is null;
go

--15. Write a query to find all BusinessEntityID values that are present in both the Person.Person table and the Sales.Customer table.
--    - Tables: Person.Person /p, Sales.Customer /c
 
 /* JOIN method */
 select
	p.BusinessEntityID as PresentInBothTable
 from Person.Person as p
 inner join Sales.Customer as c
	on p.BusinessEntityID = c.PersonID
 order by PresentInBothTable;
 go

 /*INTERSECT method */
SELECT 
	BusinessEntityID 
FROM Person.Person
	INTERSECT	--finds exact matching rows from two SELECT statements
SELECT 
	PersonID 
FROM Sales.Customer
ORDER BY BusinessEntityID;
go