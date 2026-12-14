USE ayo_booking;

ALTER TABLE fields
  ADD COLUMN address VARCHAR(255) DEFAULT NULL AFTER description;

UPDATE fields
SET name = 'Derby Mini Soccer Kota Batu',
    address = 'Jl. Sumber Urip, Tlekung, Kec. Junrejo, Kota Batu, Jawa Timur 65327',
    image_url = 'assets/images/minisoccer_field.jpg'
WHERE name = 'Minisoccer Field A';

UPDATE fields
SET name = 'Surabaya Mini Soccer',
    address = 'Jln. Raya Kuwukan No. 61, Dk Kuwukan 1 No.1, RT.1/RW.6, Lontar, Kec. Sambikerep, Surabaya, Jawa Timur 60216',
    image_url = 'assets/images/minisoccer_field.jpg'
WHERE name = 'Minisoccer Field B';

UPDATE fields
SET name = 'JUNGLE PADEL SURABAYA',
    address = 'CBD CF-11, Citraland, Made, Kec. Sambikerep, Surabaya, Jawa Timur 60219',
    image_url = 'assets/images/padel_court.jpg'
WHERE name = 'Padel Court A';

UPDATE fields
SET name = 'Alma Padel',
    address = 'Blok G No.2B, Jl. Bukit Darmo Golf, Pradahkalikendal, Kec. Dukuhpakis, Surabaya, Jawa Timur 60226',
    image_url = 'assets/images/padel_court.jpg'
WHERE name = 'Padel Court B';

UPDATE fields
SET address = 'Jl. Mayjen HR. Muhammad, Surabaya'
WHERE name = 'Surabaya Padel Club';

UPDATE fields
SET address = 'Jl. Raya Menganti Wiyung, Surabaya'
WHERE name = 'Graha Mini Soccer Arena';
