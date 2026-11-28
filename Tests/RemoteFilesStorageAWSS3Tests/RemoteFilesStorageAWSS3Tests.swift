import Foundation
import NIOCore
import SotoS3
import Testing
@testable import RemoteFilesStorage
@testable import RemoteFilesStorageAWSS3

@Suite("RemoteFilesStorageAWSS3")
struct RemoteFilesStorageAWSS3Tests {
    let testBucket = "test-bucket"

    private func makeStorage(mock: MockS3Service) -> RemoteFilesStorageAWSS3 {
        RemoteFilesStorageAWSS3(s3: mock, bucket: testBucket)
    }

    // MARK: - GET

    @Test
    func getReturnsBodyData() async throws {
        let mock = MockS3Service()
        let expected = Data("hello world".utf8)
        mock.getObjectHandler = { _ in MockS3Service.makeGetObjectOutput(data: expected) }

        let storage = makeStorage(mock: mock)
        let result = try await storage.get(key: "file.txt")

        #expect(result == expected)
        #expect(mock.getObjectCalls.count == 1)
        #expect(mock.getObjectCalls.first?.bucket == testBucket)
        #expect(mock.getObjectCalls.first?.key == "file.txt")
    }

    @Test
    func getReturnsEmptyDataWhenBodyEmpty() async throws {
        let mock = MockS3Service()
        mock.getObjectHandler = { _ in MockS3Service.makeGetObjectOutputEmpty() }

        let storage = makeStorage(mock: mock)
        let result = try await storage.get(key: "empty.txt")

        #expect(result.isEmpty)
    }

    @Test
    func getPropagatesS3Error() async throws {
        let mock = MockS3Service()
        mock.getObjectHandler = { _ in throw TestError.simulated }

        let storage = makeStorage(mock: mock)

        await #expect(throws: TestError.self) {
            _ = try await storage.get(key: "file.txt")
        }
    }

    // MARK: - LS

    @Test
    func lsReturnsKeys() async throws {
        let mock = MockS3Service()
        let expectedKeys = ["a.txt", "b.txt", "c.txt"]
        mock.listObjectsV2Handler = { _ in MockS3Service.makeListOutput(keys: expectedKeys) }

        let storage = makeStorage(mock: mock)
        let result = try await storage.ls()

        #expect(result == expectedKeys)
        #expect(mock.listObjectsV2Calls.count == 1)
        #expect(mock.listObjectsV2Calls.first?.bucket == testBucket)
    }

    @Test
    func lsWithPrefix() async throws {
        let mock = MockS3Service()
        mock.listObjectsV2Handler = { input in
            #expect(input.prefix == "photos/")
            return MockS3Service.makeListOutput(keys: ["photos/a.jpg"])
        }

        let storage = makeStorage(mock: mock)
        let result = try await storage.ls(key: "photos/")

        #expect(result == ["photos/a.jpg"])
    }

    @Test
    func lsHandlesPagination() async throws {
        let mock = MockS3Service()
        var callCount = 0
        mock.listObjectsV2Handler = { input in
            callCount += 1
            if callCount == 1 {
                #expect(input.continuationToken == nil)
                return MockS3Service.makeListOutput(
                    keys: ["a.txt"],
                    isTruncated: true,
                    continuationToken: "token-page-2"
                )
            } else {
                #expect(input.continuationToken == "token-page-2")
                return MockS3Service.makeListOutput(keys: ["b.txt"])
            }
        }

        let storage = makeStorage(mock: mock)
        let result = try await storage.ls()

        #expect(result == ["a.txt", "b.txt"])
        #expect(mock.listObjectsV2Calls.count == 2)
    }

    @Test
    func lsReturnsEmptyWhenNoContents() async throws {
        let mock = MockS3Service()
        mock.listObjectsV2Handler = { _ in
            S3.ListObjectsV2Output(contents: nil, isTruncated: false)
        }

        let storage = makeStorage(mock: mock)
        let result = try await storage.ls()

        #expect(result.isEmpty)
    }

    // MARK: - PUT (key, data)

    @Test
    func putSendsCorrectRequest() async throws {
        let mock = MockS3Service()
        mock.putObjectHandler = { _ in MockS3Service.makePutObjectOutput() }

        let storage = makeStorage(mock: mock)
        let data = Data("content".utf8)
        try await storage.put(key: "path/file.txt", data: data)

        #expect(mock.putObjectCalls.count == 1)
        let call = try #require(mock.putObjectCalls.first)
        #expect(call.bucket == testBucket)
        #expect(call.key == "path/file.txt")
        #expect(call.contentLength == Int64(data.count))
    }

    @Test
    func putWithNilAclOmitsHeader() async throws {
        let mock = MockS3Service()
        mock.putObjectHandler = { input in
            #expect(input.acl == nil)
            return MockS3Service.makePutObjectOutput()
        }

        let storage = makeStorage(mock: mock)
        try await storage.put(key: "file.txt", data: Data("x".utf8))
    }

    @Test
    func putWithAclSetsHeader() async throws {
        let mock = MockS3Service()
        mock.putObjectHandler = { input in
            #expect(input.acl == .publicRead)
            return MockS3Service.makePutObjectOutput()
        }

        let storage = makeStorage(mock: mock)
        try await storage.put(key: "file.txt", data: Data("x".utf8), acl: .publicRead)
    }

    @Test
    func putPropagatesS3Error() async throws {
        let mock = MockS3Service()
        mock.putObjectHandler = { _ in throw TestError.simulated }

        let storage = makeStorage(mock: mock)

        await #expect(throws: TestError.self) {
            try await storage.put(key: "file.txt", data: Data("x".utf8))
        }
    }

    // MARK: - DELETE

    @Test
    func deleteSendsCorrectRequest() async throws {
        let mock = MockS3Service()
        mock.deleteObjectHandler = { _ in MockS3Service.makeDeleteObjectOutput() }

        let storage = makeStorage(mock: mock)
        try await storage.delete(key: "path/file.txt")

        #expect(mock.deleteObjectCalls.count == 1)
        let call = try #require(mock.deleteObjectCalls.first)
        #expect(call.bucket == testBucket)
        #expect(call.key == "path/file.txt")
    }

    @Test
    func deletePropagatesS3Error() async throws {
        let mock = MockS3Service()
        mock.deleteObjectHandler = { _ in throw TestError.simulated }

        let storage = makeStorage(mock: mock)

        await #expect(throws: TestError.self) {
            try await storage.delete(key: "file.txt")
        }
    }

    // MARK: - ACL mapping

    @Test
    func aclMappingCoversAllCases() async throws {
        let mock = MockS3Service()
        var receivedAcls: [S3.ObjectCannedACL?] = []
        mock.putObjectHandler = { input in
            receivedAcls.append(input.acl)
            return MockS3Service.makePutObjectOutput()
        }

        let storage = makeStorage(mock: mock)
        let data = Data("x".utf8)

        try await storage.put(key: "1", data: data, acl: .ownerRead)
        try await storage.put(key: "2", data: data, acl: .ownerFullControl)
        try await storage.put(key: "3", data: data, acl: .publicRead)
        try await storage.put(key: "4", data: data, acl: .publicReadWrite)
        try await storage.put(key: "5", data: data)

        #expect(receivedAcls == [
            .bucketOwnerRead,
            .bucketOwnerFullControl,
            .publicRead,
            .publicReadWrite,
            nil
        ])
    }
}

// MARK: - Test helpers

enum TestError: Error {
    case simulated
}
