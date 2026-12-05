USE ayo_booking;

ALTER TABLE fields
  ADD COLUMN image_url VARCHAR(500) DEFAULT NULL AFTER description;

UPDATE fields
SET name = 'Nisrina Futsal Center',
    description = 'No 103 Sambikerep, Jl. Made Barat, Made, Surabaya Barat, Surabaya, Jawa Timur 60219',
    image_url = 'https://media.istockphoto.com/id/153971273/id/foto/pemandangan-dari-sudut-di-dalam-aula-gym-sekolah-yang-menyala.jpg?s=1024x1024&w=is&k=20&c=OE3i1xgYHRuHL5rT6PBhpQz-apQ0iRs-vbzyzta81TQ='
WHERE id = 1 AND category_id = 1;

UPDATE fields
SET name = 'Baskhara Futsal Arena',
    description = 'Jl. Manyar Jaya Praja I No.47, Menur Pumpungan, Kec. Sukolilo, Surabaya, Jawa Timur 60118',
    image_url = 'https://media.istockphoto.com/id/481204432/id/foto/aula-permainan-olahraga.jpg?s=1024x1024&w=is&k=20&c=uAmO35_JiNOkNAKUL9MXf2VNu31u5zBtXicn6g0tqOQ='
WHERE id = 2 AND category_id = 1;
