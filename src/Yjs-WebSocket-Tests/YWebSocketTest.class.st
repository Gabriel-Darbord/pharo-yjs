"
I test how the bytes of a WebSocket are read and written, on a stream in memory.
"
Class {
	#name : 'YWebSocketTest',
	#superclass : 'TestCase',
	#category : 'Yjs-WebSocket-Tests',
	#package : 'Yjs-WebSocket-Tests'
}

{ #category : 'running' }
YWebSocketTest >> connectedPair [
	"Answer two WebSockets that are connected to each other."

	| listener client server |
	listener := Socket newTCP.
	client := Socket newTCP.
	server := [
		          listener listenOn: 0 backlogSize: 5 interface: #[ 127 0 0 1 ].
		          client connectTo: #[ 127 0 0 1 ] port: listener localPort.
		          listener waitForAcceptFor: 5 ] ensure: [ listener destroy ].
	^ {
		  server.
		  client } collect: [ :each | YWebSocket onStream: (ZdcSocketStream on: each) ]
]

{ #category : 'running' }
YWebSocketTest >> read: aByteArray [
	"Answer the messages in some bytes, and the socket that read them."

	| socket messages |
	socket := YWebSocket new.
	socket maximumMessageSize: 70000.
	socket instVarNamed: #stream put: aByteArray readStream.
	messages := OrderedCollection new.
	[ [ socket isEnding ] whileFalse: [ socket readMessage ifNotNil: [ :bytes | messages add: bytes ] ] ]
		on: ConnectionClosed
		do: [ :error |  ].
	^ {
		  messages asArray.
		  socket }
]

{ #category : 'tests' }
YWebSocketTest >> testBrokenFrames [

	self assert: (self read: #[ 129 1 65 ]) last closeCode equals: 1003.
	self assert: (self read: #[ 128 1 65 ]) last closeCode equals: 1002.
	self assert: (self read: #[ 2 1 65 130 1 65 ]) last closeCode equals: 1002.
	self assert: (self read: #[ 137 126 1 1 ]) last closeCode equals: 1002.
	self assert: (self read: #[ 130 5 1 1 ]) last closeCode equals: 1006.
	self assert: (self read: #[  ]) last closeCode equals: 1006
]

{ #category : 'tests' }
YWebSocketTest >> testCloseFrame [

	| socket |
	socket := (self read: #[ 136 4 17 48 110 111 ]) last.
	self assert: socket closeCode equals: 4400.
	self assert: socket closeReason equals: 'no'
]

{ #category : 'tests' }
YWebSocketTest >> testLongMessages [

	| body |
	body := ByteArray new: 300 withAll: 5.
	self assert: (self read: #[ 130 126 1 44 ] , body) first equals: { body }.
	body := ByteArray new: 70000 withAll: 5.
	self assert: (self read: #[ 130 127 0 0 0 0 0 1 17 112 ] , body) first equals: { body }
]

{ #category : 'tests' }
YWebSocketTest >> testLongReasonIsCutBetweenCharacters [

	| reason |
	reason := YWebSocket new shortened: ('a' , (String new: 100 withAll: (Character value: 233))) utf8Encoded.
	self assert: reason size equals: 123.
	self assert: reason utf8Decoded size equals: 62.
	reason := YWebSocket new shortened: (String new: 100 withAll: (Character value: 233)) utf8Encoded.
	self assert: reason size equals: 122
]

{ #category : 'tests' }
YWebSocketTest >> testMaskedMessage [

	self assert: (self read: #[ 130 131 1 2 3 4 1 2 3 ]) first equals: #( #[ 0 0 0 ] )
]

{ #category : 'tests' }
YWebSocketTest >> testParts [

	self assert: (self read: #[ 2 1 7 137 0 0 2 8 9 128 0 130 1 1 ]) first equals: #( #[ 7 8 9 ] #[ 1 ] )
]

{ #category : 'tests' }
YWebSocketTest >> testSizesAroundTheLimits [
	"Up to 125 the size is in one byte, up to 65535 in two more, and beyond in eight."

	{
		(125 -> #[ 130 125 ]).
		(126 -> #[ 130 126 0 126 ]).
		(127 -> #[ 130 126 0 127 ]).
		(128 -> #[ 130 126 0 128 ]).
		(65535 -> #[ 130 126 255 255 ]).
		(65536 -> #[ 130 127 0 0 0 0 0 1 0 0 ]) } do: [ :each |
			| body |
			body := ByteArray new: each key withAll: 5.
			self assert: (self read: each value , body) first equals: { body } ]
]

{ #category : 'tests' }
YWebSocketTest >> testTooLargeMessage [
	"It is refused before its bytes are read."

	| socket |
	socket := (self read: #[ 130 127 0 0 0 0 0 1 17 113 ]) last.
	self assert: socket closeCode equals: 4413.
	socket := (self read: #[ 2 127 0 0 0 0 0 1 17 112 ] , (ByteArray new: 70000) , #[ 128 1 ]) last.
	self assert: socket closeCode equals: 4413
]

{ #category : 'tests' }
YWebSocketTest >> testWaitForSpaceGrows [
	"A large document would wait too long for a reader that is fast, and one that sleeps would cost too much."

	| delays |
	delays := OrderedCollection with: 1.
	6 timesRepeat: [ delays addLast: (YSocket basicNew retryDelayAfter: delays last) ].
	self assert: delays asArray equals: #( 1 2 4 8 16 20 20 )
]

{ #category : 'tests' }
YWebSocketTest >> testWriterAndReaderWaitTogether [
	"The one who gets the large messages rests now and then, so that the network is full, and writes small messages all the time. On Linux a plain socket stops here."

	| pair count arrived writing |
	pair := self connectedPair.
	pair first maximumWaitingSize: 200000000.
	count := 0.
	arrived := Semaphore new.
	[
		[ pair first runWith: [ :bytes |  ] ] fork.
		[
			pair last runWith: [ :bytes |
					count := count + 1.
					count \\ 5 = 0 ifTrue: [ 50 milliSeconds wait ].
					count = 100 ifTrue: [ arrived signal ] ] ] fork.
		writing := [
			           [
				           pair last sendBytes: #[ 1 2 3 ].
				           1 milliSeconds wait ] repeat ] fork.
		100 timesRepeat: [ pair first sendBytes: (ByteArray new: 1000000) ].
		arrived waitTimeoutSeconds: 20.
		self assert: count equals: 100 ] ensure: [
			writing ifNotNil: [ writing terminate ].
			pair do: [ :each | each break ] ]
]
