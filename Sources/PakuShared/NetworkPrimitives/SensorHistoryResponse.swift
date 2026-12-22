//
//  SensorHistoryResponse.swift
//
//
//  Created by Kyle Bashour on 6/20/23.
//

import Foundation

public struct SensorHistoryResponse: Codable, Sendable {
    public struct DataPoint: Codable, Equatable, Hashable, Sendable {
        public var timestamp: Date
        public var pm1_0: Double?
        public var pm2_5: Double?
        public var pm10_0: Double?
        public var humidity: Int?
        public var rawHumidity: Int?
        public var temperature: Int?
        public var voc: Double?
        public var confidence: Int?

        /// The humidity to give the EPA conversion. Older servers and caches
        /// carry only `humidity`.
        public var epaHumidity: Int? { rawHumidity ?? humidity }

        public init(
            timestamp: Date,
            pm1_0: Double?,
            pm2_5: Double?,
            pm10_0: Double?,
            humidity: Double?,
            temperature: Double?,
            voc: Double?,
            confidence: Int?,
            rawHumidity: Double? = nil
        ) {
            self.timestamp = timestamp
            self.pm1_0 = pm1_0
            self.pm2_5 = pm2_5
            self.pm10_0 = pm10_0
            self.humidity = humidity.map(Int.init)
            self.rawHumidity = rawHumidity.map(Int.init)
            self.temperature = temperature.map(Int.init)
            self.voc = voc
            self.confidence = confidence
        }
    }

    public var sensorID: Int
    public var data: [DataPoint]

    public init(sensorID: Int, data: [DataPoint]) {
        self.sensorID = sensorID
        self.data = data
    }
}
