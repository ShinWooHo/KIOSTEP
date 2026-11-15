package com.example.kiostep.train.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "train_station")
@Getter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TrainStation {

    @Id
    @Column(name = "id", nullable = false, length = 20)
    private String id;

    @Column(name = "name", nullable = false, length = 30)
    private String name;

    @Column(name = "city_code", nullable = false, length = 5)
    private String cityCode;

    @Column(name = "is_major", nullable = false)
    private boolean major;

    @Column(name = "sort_order", nullable = false)
    private int sortOrder;
}
