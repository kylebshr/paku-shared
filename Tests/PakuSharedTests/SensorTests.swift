import Foundation
import Testing
@testable import PakuShared

@Suite("Sensor")
struct SensorTests {
    @Test("Each period reads its own average", arguments: [
        (period: AverageTimePeriod.now, expected: 10.0),
        (period: .tenMinutes, expected: 20.0),
        (period: .halfHour, expected: 30.0),
        (period: .oneHour, expected: 40.0),
    ])
    func eachPeriodReadsItsOwnAverage(period: AverageTimePeriod, expected: Double) throws {
        let sensor = try Sensor.stub(
            pm2_5: 10, pm2_5_10minute: 20, pm2_5_30minute: 30, pm2_5_60minute: 40
        )

        #expect(sensor.pm2_5(for: period) == expected)
    }

    @Test("channelFlags carries through from the response", arguments: [
        ChannelFlags.normal, .aDowngraded, .bDowngraded, .bothDowngraded,
    ])
    func channelFlagsCarriesThroughFromResponse(flags: ChannelFlags) throws {
        let sensor = try Sensor.stub(channelFlags: flags)
        #expect(sensor.channelFlags == flags)
    }

    /// Sensor values encoded by app versions that predate the field must
    /// keep decoding.
    @Test("Decoding without channelFlags yields nil")
    func decodingWithoutChannelFlagsIsNil() throws {
        let data = try encoded(Sensor.stub(channelFlags: .normal), omitting: "channelFlags")

        let decoded = try JSONDecoder().decode(Sensor.self, from: data)
        #expect(decoded.channelFlags == nil)
    }

    @Test("The EPA conversion uses raw humidity", arguments: [
        1, SensorIDSpace.airGradientSensorID(locationID: 89),
    ])
    func epaUsesRawHumidity(id: Int) throws {
        let sensor = try Sensor.stub(id: id, humidity: 73, rawHumidity: 52, pm2_5: 40)
        let expectedPM2_5 = AQI.correctedPM2_5(
            for: 40, humidity: 52, conversion: .EPA, location: .outdoors, source: sensor.source
        )

        #expect(sensor.humidity == 73)
        #expect(sensor.epaHumidity == 52)
        #expect(
            sensor.aqiValue(period: .now, conversion: .EPA)
                == AQI.value(for: 40, humidity: 52, conversion: .EPA, location: .outdoors, source: sensor.source)
        )
        #expect(
            sensor.aqhiValue(period: .now, conversion: .EPA)
                == AQI.aqhi(for: expectedPM2_5, humidity: nil, conversion: .none, location: .outdoors, source: sensor.source)
        )
        #expect(
            sensor.aqhiPlusValue(period: .now, conversion: .EPA)
                == AQI.aqhiPlus(for: expectedPM2_5, humidity: nil, conversion: .none, location: .outdoors, source: sensor.source)
        )
    }

    @Test("Clean air at an AirGradient monitor reads zero")
    func airGradientCleanAirReadsZero() throws {
        let sensor = try Sensor.stub(
            id: SensorIDSpace.airGradientSensorID(locationID: 89), humidity: 73, rawHumidity: 52, pm2_5: 0
        )
        #expect(sensor.aqiValue(period: .now, conversion: .EPA) == 0)
    }

    @Test("Responses without rawHumidity fall back to humidity")
    func epaHumidityFallsBackForResponses() throws {
        let data = try JSONEncoder().encode(SensorResponse.stub(
            humidity: 56, pm2_5_10minute: 10, pm2_5_30minute: 10, pm2_5_60minute: 10
        ))
        #expect(!String(decoding: data, as: UTF8.self).contains("rawHumidity"))

        let sensor = try Sensor(response: JSONDecoder().decode(SensorResponse.self, from: data))
        #expect(sensor.rawHumidity == nil)
        #expect(sensor.epaHumidity == 56)
    }

    @Test("History points without rawHumidity fall back to humidity")
    func epaHumidityFallsBackForHistory() throws {
        let json = #"{"timestamp": 1000000, "pm2_5": 10, "humidity": 56}"#
        let point = try JSONDecoder().decode(SensorHistoryResponse.DataPoint.self, from: Data(json.utf8))

        #expect(point.rawHumidity == nil)
        #expect(point.epaHumidity == 56)
    }
}
