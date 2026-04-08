/*
    CHUYỂN KHOẢN NGÂN HÀNG: TK A --> TK B
    INPUT: TKA, TKB, amount
    Các bước thực hiện chuyển khoản:
    1. Kiểm tra TKA, TKB
    2. Trừ tiền tài khoản A
    3. Kiểm tra số dư tài khoản A < 0 ? rollback
    4. Tạo giao dịch chuyển khoản
    5. Cộng tiền tài khoản B
*/
create table accounts
(
    acc_id      serial primary key,
    acc_name    varchar(100),
    acc_balance float,
    acc_status  boolean default true
);
create table Transactions
(
    trans_id       serial primary key,
    acc_sender_id  int,
    foreign key (acc_sender_id) references accounts (acc_id),
    acc_recieve_id int,
    foreign key (acc_recieve_id) references accounts (acc_id),
    trans_amount   float
);
create or replace procedure funds_transfer(
    sender_id int,
    recieve_id int,
    amount_in float
)
    language plpgsql as
$$
declare
    cnt_acc int;
begin
    -- Bắt đầu quản lý transaction
    begin
        -- 1. Kiểm tra tài khoản gửi và tài khoản nhận
        select count(a.acc_id)
        into cnt_acc
        from accounts a
        where (a.acc_id = sender_id or a.acc_id = recieve_id)
          and a.acc_status;
        if cnt_acc != 2 then
            -- Thông báo lỗi và dừng giao dịch
            raise exception 'Thông tin tài khoản không đúng';
        end if;
        -- 2. Trừ tiền tài khoản gửi
        update accounts
        set acc_balance = acc_balance - amount_in
        where acc_id = sender_id;
        -- 3. Kiểm tra số dư tài khoản gửi
        if (select acc_balance from accounts where acc_id = sender_id) < 0 then
            raise exception 'Số dư tài khoản không đủ';
        end if;
        -- 4. Ghi dữ liệu giao dịch ra bảng transactions
        insert into transactions(acc_sender_id, acc_recieve_id, trans_amount)
        values (sender_id, recieve_id, amount_in);
        -- 5. Cộng tiền tài khoản nhận
        update accounts
        set acc_balance = acc_balance + amount_in
        where acc_id = recieve_id;
        -- Hoàn tất giao dịch, commit dữ liệu
        COMMIT;
        -- Xử lý lỗi
    EXCEPTION
        when others then
            -- rollback lại transaction
            rollback;
            -- Đẩy exception lên mức cao nhất của hệ thống để xử lý
            raise;
    end;
end;
$$;
insert into accounts(acc_name, acc_balance)
values ('Nguyễn Văn A', 100000),
       ('Nguyễn Văn B', 30000);
select *
from accounts;
select *
from transactions;
call funds_transfer(1, 2, 30000);
call funds_transfer(1, 3, 10000);
call funds_transfer(1, 2, 150000);
/*
    Viết procedure sử dụng transaction để quản lý nghiệp vụ bán hàng:
    1. Tạo các bảng:
        - Product: pro_id, pro_name, pro_price, pro_quantity
        - Orders: order_id, pro_id, order_quantity, order_price, total_amount
    2. Viết procedure thực hiện các công việc:
        - Tạo 1 hóa đơn mua hàng
        - Kiểm tra số lượng mua có lớn hơn số lượng tồn kho không,
            nêú lớn hơn rollback và thông báo số lượng tồn kho không đủ
        - Cập nhật lại số lượng tồn kho của sản phẩm
*/