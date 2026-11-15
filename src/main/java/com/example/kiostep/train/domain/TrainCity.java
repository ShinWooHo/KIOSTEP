package com.example.kiostep.train.domain;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "train_city")
@Getter
@NoArgsConstructor
@AllArgsConstructor
public class TrainCity {

    /**
     * citycode: 11, 21 ...
     */
    @Id
    @Column(name = "city_code", nullable = false, length = 5)
    private String cityCode;

    /**
     * cityname: 서울특별시...
     */
    @Column(name = "city_name", nullable = false, length = 30)
    private String cityName;
}
