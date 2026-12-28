"
I test a server and its clients over real connections on this computer.
"
Class {
	#name : 'YServerTest',
	#superclass : 'TestCase',
	#instVars : [
		'server',
		'clients',
		'errors'
	],
	#category : 'Yjs-WebSocket-Tests',
	#package : 'Yjs-WebSocket-Tests'
}

{ #category : 'running' }
YServerTest >> clientFor: aString [
	"Answer a client that has the document with this name."

	| client |
	client := self unconnectedClientFor: aString.
	client
		connect;
		waitUntilSynced.
	^ client
]

{ #category : 'private' }
YServerTest >> processesOf: aClient [
	"Answer the processes that still work for the client."

	^ Process allSubInstances select: [ :each |
			  (each name beginsWith: 'Yjs client') and: [
					  each isTerminated not and: [
						  each suspendedContext isNotNil and: [ each suspendedContext stack anySatisfy: [ :context | context receiver == aClient ] ] ] ] ]
]

{ #category : 'running' }
YServerTest >> roomNamed: aString [

	^ (server instVarNamed: #rooms) at: aString
]

{ #category : 'running' }
YServerTest >> setUp [

	super setUp.
	clients := OrderedCollection new.
	errors := OrderedCollection new.
	server := YServer on: 0.
	server whenErrorDo: [ :error | errors add: error ].
	server start
]

{ #category : 'running' }
YServerTest >> statusOf: aDictionary at: aString [
	"Answer the status with which the server answers a request with these headers."

	| http |
	http := ZnClient new
		        url: 'http://localhost:' , server port printString , aString;
		        enforceHttpSuccess: false;
		        timeout: 5;
		        yourself.
	aDictionary keysAndValuesDo: [ :key :value | http headerAt: key put: value ].
	http get.
	http close.
	^ http response code
]

{ #category : 'tests - limits' }
YServerTest >> takePlacesIn: aCollection [
	"Take all places for semaphores that the virtual machine has now, as other code with sockets or files may do."

	| semaphore |
	[
	(Smalltalk externalObjects includes: nil) not and: [ Smalltalk externalObjects size + 20 > Smalltalk vm maxExternalSemaphores ] ]
		whileFalse: [
				semaphore := Semaphore new.
				aCollection add: semaphore.
				Smalltalk registerExternalObject: semaphore ]
]

{ #category : 'running' }
YServerTest >> tearDown [

	clients do: [ :each | each release ].
	server stop.
	super tearDown
]

{ #category : 'tests - awareness' }
YServerTest >> testAwareness [

	| here there |
	here := self clientFor: 'notes'.
	there := self clientFor: 'notes'.
	here awareness localStateAt: 'name' put: 'Ada'.
	self waitUntil: [
		((there awareness stateOf: here awareness clientId) ifNotNil: [ :state | state at: 'name' ifAbsent: [ nil ] ]) = 'Ada' ].
	here disconnect.
	self waitUntil: [ (there awareness stateOf: here awareness clientId) isNil ].
	self assert: there awareness clients equals: { there awareness clientId }
]

{ #category : 'tests - limits' }
YServerTest >> testBadBytes [
	"Who sends them is sent away. The others go on."

	| good bad socket |
	good := self clientFor: 'notes'.
	socket := YWebSocket to: server url , '/notes'.
	socket sendBytes: #[ 0 2 5 1 ].
	socket runWith: [ :bytes |  ].
	self assert: socket closeCode equals: 4400.
	self assert: errors size equals: 1.
	bad := self clientFor: 'notes'.
	(self textOf: good) add: 'Hello'.
	self waitUntil: [ (self textOf: bad) string = 'Hello' ]
]

{ #category : 'tests - awareness' }
YServerTest >> testBrokenConnectionIsNoticed [

	| here there |
	here := self clientFor: 'notes'.
	there := self clientFor: 'notes'.
	here awareness localStateAt: 'name' put: 'Ada'.
	self waitUntil: [ (there awareness stateOf: here awareness clientId) isNotNil ].
	here maximumDelay: 300.
	here breakConnection.
	self waitUntil: [ (there awareness stateOf: here awareness clientId) isNil ].
	self waitUntil: [ (there awareness stateOf: here awareness clientId) isNotNil ]
]

{ #category : 'tests - documents' }
YServerTest >> testChangeInTheServer [

	| client |
	client := self clientFor: 'notes'.
	((server documentNamed: 'notes') getText: 'text') add: 'Hello'.
	self waitUntil: [ (self textOf: client) string = 'Hello' ]
]

{ #category : 'tests - limits' }
YServerTest >> testChangesInTheServerCount [

	| client refusal |
	server maximumDocumentSize: 1000.
	client := self clientFor: 'notes'.
	client whenRefusedDo: [ :event | refusal := event ].
	((server documentNamed: 'notes') getText: 'text') add: (String new: 900 withAll: $a).
	self waitUntil: [ (self textOf: client) size = 900 ].
	(self textOf: client) add: (String new: 200 withAll: $b).
	self waitUntil: [ refusal isNotNil ].
	self assert: refusal code equals: 4413
]

{ #category : 'tests - documents' }
YServerTest >> testChangesWithoutConnection [
	"Both ends go on alone and are the same in the end."

	| here there |
	here := self clientFor: 'notes'.
	there := self clientFor: 'notes'.
	(self textOf: here) add: 'ab'.
	self waitUntil: [ (self textOf: there) string = 'ab' ].
	here disconnect.
	self waitUntil: [ here isConnected not ].
	(self textOf: here) insert: '1' at: 1.
	(self textOf: there) add: '2'.
	here connect.
	self waitUntil: [ (self textOf: here) string = '1ab2' and: [ (self textOf: there) string = '1ab2' ] ]
]

{ #category : 'tests - awareness' }
YServerTest >> testClientThatIsNotGone [
	"When the server says by mistake that a client is gone, the client answers at once."

	| here there room |
	here := self clientFor: 'notes'.
	there := self clientFor: 'notes'.
	room := self roomNamed: 'notes'.
	self waitUntil: [ (there awareness stateOf: here awareness clientId) isNotNil ].
	room awareness removeAll: { here awareness clientId } origin: nil.
	self waitUntil: [ (room awareness stateOf: here awareness clientId) isNotNil ].
	self waitUntil: [ (there awareness stateOf: here awareness clientId) isNotNil ]
]

{ #category : 'tests - documents' }
YServerTest >> testConnectAgainAtOnce [
	"The process of the first connection ends, and only the second one goes on."

	| here there |
	here := self clientFor: 'notes'.
	there := self clientFor: 'notes'.
	here awareness localStateAt: 'name' put: 'Ada'.
	3 timesRepeat: [
			here
				disconnect;
				connect ].
	here waitUntilSynced.
	self waitUntil: [ (self roomNamed: 'notes') connections size = 2 ].
	(self textOf: there) add: 'a'.
	self waitUntil: [ (self textOf: here) string = 'a' ].
	self waitUntil: [ (there awareness stateOf: here awareness clientId) isNotNil ].
	here release.
	self waitUntil: [ (self roomNamed: 'notes') connections size = 1 ].
	(self textOf: there) add: 'b'.
	self waitUntil: [ ((server documentNamed: 'notes') getText: 'text') string = 'ab' ].
	self assert: (self textOf: here) string equals: 'a'.
	self assert: (there awareness stateOf: here awareness clientId) isNil
]

{ #category : 'tests - limits' }
YServerTest >> testDeletionsThatMakeTheDocumentLarger [
	"A deletion is a small message, but it cuts the text in pieces."

	| client text refusal |
	server maximumDocumentSize: 134.
	client := self unconnectedClientFor: 'notes'.
	client document clientId: 7.
	client whenRefusedDo: [ :event | refusal := event ].
	client
		connect;
		waitUntilSynced.
	text := self textOf: client.
	text add: (String new: 100 withAll: $a).
	self waitUntil: [ ((server documentNamed: 'notes') getText: 'text') size = 100 ].
	self assert: refusal isNil.
	client document transact: [ 90 to: 10 by: -10 do: [ :index | text removeAt: index ] ].
	self waitUntil: [ refusal isNotNil ].
	self assert: refusal code equals: 4413.
	self assert: ((server documentNamed: 'notes') getText: 'text') size equals: 100
]

{ #category : 'tests - documents' }
YServerTest >> testDisconnectWhileStatusIsTold [
	"Whoever hears of a status may disconnect the client at once. Then nothing of it goes on."

	#( #connecting #connected ) do: [ :symbol |
			| client heard |
			heard := OrderedCollection new.
			client := self unconnectedClientFor: 'notes'.
			client whenStatusChangedDo: [ :event |
					heard add: event status.
					event status = symbol ifTrue: [ client disconnect ] ].
			client connect.
			self waitUntil: [ heard includes: #disconnected ].
			self waitUntil: [ (self processesOf: client) isEmpty ].
			self waitUntil: [ server names isEmpty ].
			self assert: client status equals: #disconnected.
			self assert: heard last equals: #disconnected ]
]

{ #category : 'tests - documents' }
YServerTest >> testDocumentThatWaitsIsKept [
	"Nothing can be read in it yet, but it is not empty."

	| client updates source |
	updates := OrderedCollection new.
	source := YDocument new.
	source whenUpdatedDo: [ :event | updates add: event update ].
	(source getText: 'text')
		add: 'a';
		add: 'b'.
	client := self unconnectedClientFor: 'notes'.
	client document applyUpdate: updates second.
	client
		connect;
		waitUntilSynced.
	self waitUntil: [ (self roomNamed: 'notes') document isWaiting ].
	client disconnect.
	self waitUntil: [ (self roomNamed: 'notes') connections isEmpty ].
	client := self clientFor: 'notes'.
	self assert: client document isWaiting.
	client document applyUpdate: updates first.
	self assert: (self textOf: client) string equals: 'ab'
]

{ #category : 'tests - documents' }
YServerTest >> testDocumentsAreApart [

	| here there |
	here := self clientFor: 'one'.
	there := self clientFor: 'two'.
	(self textOf: here) add: 'Hello'.
	self waitUntil: [ (server documentNamed: 'one') stateVector isEmpty not ].
	self assertEmpty: (server documentNamed: 'two') stateVector.
	self assertEmpty: (self textOf: there)
]

{ #category : 'tests - documents' }
YServerTest >> testEmptyDocumentIsNotKept [

	| client |
	client := self clientFor: 'nothing'.
	self assert: server names equals: #( 'nothing' ).
	client disconnect.
	self waitUntil: [ server names isEmpty ]
]

{ #category : 'tests - limits' }
YServerTest >> testErrorBlockThatFails [

	| socket |
	server whenErrorDo: [ :error |
			errors add: error.
			self error: 'This block fails' ].
	socket := self webSocketFor: 'notes'.
	socket sendBytes: #[ 0 2 5 1 ].
	socket runWith: [ :bytes |  ].
	self assert: socket closeCode equals: 4400.
	self assert: errors size equals: 1.
	self clientFor: 'notes'
]

{ #category : 'tests - documents' }
YServerTest >> testFolder [

	| client directory |
	directory := FileSystem memory / 'documents'.
	server folder: directory.
	client := self clientFor: 'notes'.
	(self textOf: client) add: 'Hello'.
	self waitUntil: [ ((server documentNamed: 'notes') getText: 'text') size = 5 ].
	server release: 'notes'.
	client disconnect.
	self waitUntil: [ server names isEmpty ].
	self assert: (((YDocumentFolder on: directory) open: 'notes') getText: 'text') string equals: 'Hello'.
	self assert: (self textOf: (self clientFor: 'notes')) string equals: 'Hello'
]

{ #category : 'tests - limits' }
YServerTest >> testFullDocumentCanBeMadeSmaller [

	| client |
	server maximumDocumentSize: 1000.
	client := self clientFor: 'notes'.
	(self textOf: client) add: (String new: 950 withAll: $a).
	(self textOf: client) removeFrom: 1 to: 900.
	(self textOf: client) add: (String new: 100 withAll: $b).
	self waitUntil: [ ((server documentNamed: 'notes') getText: 'text') size = 150 ].
	self assert: client isConnected
]

{ #category : 'tests - limits' }
YServerTest >> testKeptContentCounts [
	"What is deleted does not count, unless the document of the server keeps it for an undo or for a filter."

	{
		([ :document |  ] -> false).
		([ :document | (YUndoManager on: (document getText: 'text')) trackedOrigins add: YServerConnection ] -> true).
		([ :document | document collectFilter: [ :item | false ] ] -> true).
		([ :document | document isCollecting: false ] -> true) } withIndexDo: [ :each :index |
			| client document name refusal text |
			server maximumDocumentSize: 134.
			name := index printString.
			document := server documentNamed: name.
			each key value: document.
			client := self unconnectedClientFor: name.
			client document clientId: 7.
			client whenRefusedDo: [ :event | refusal := event ].
			client
				connect;
				waitUntilSynced.
			text := self textOf: client.
			text add: (String new: 100 withAll: $a).
			self waitUntil: [ (document getText: 'text') size = 100 ].
			client document transact: [
					text
						removeFrom: 1 to: 95;
						add: (String new: 80 withAll: $b) ].
			self waitUntil: [ refusal isNotNil or: [ (document getText: 'text') size = 85 ] ].
			self assert: refusal isNotNil equals: each value.
			self assert: document asUpdate size <= 134 ]
]

{ #category : 'tests - limits' }
YServerTest >> testKeptContentOfAnEndedUndoCounts [
	"The undo manager is gone, but the document still holds what was deleted."

	| client document manager refusal text |
	server maximumDocumentSize: 134.
	document := server documentNamed: 'notes'.
	document clientId: 7.
	text := document getText: 'text'.
	manager := YUndoManager on: text.
	text
		add: (String new: 100 withAll: $a);
		removeFrom: 1 to: 90.
	manager release.
	self assert: document asUpdate size > 100.
	client := self clientFor: 'notes'.
	client whenRefusedDo: [ :event | refusal := event ].
	(self textOf: client) add: (String new: 30 withAll: $b).
	self waitUntil: [ refusal isNotNil or: [ text size = 40 ] ].
	self assert: refusal code equals: 4413
]

{ #category : 'tests - documents' }
YServerTest >> testLateClientGetsAll [

	| here there |
	here := self clientFor: 'notes'.
	(self textOf: here) add: 'Hello'.
	here disconnect.
	self deny: here isConnected.
	there := self clientFor: 'notes'.
	self waitUntil: [ (self textOf: there) string = 'Hello' ]
]

{ #category : 'tests - limits' }
YServerTest >> testManyConnections [
	"A new virtual machine has places for the semaphores of 85 sockets, and here each connection has two."

	| sockets |
	sockets := (1 to: 150) collect: [ :index | self webSocketFor: 'notes' ].
	self waitUntil: [ (self roomNamed: 'notes') connections size = 150 ].
	sockets do: [ :each | each break ].
	self waitUntil: [ server names isEmpty ].
	(self textOf: (self clientFor: 'notes')) add: 'Hello'.
	self waitUntil: [ ((server documentNamed: 'notes') getText: 'text') string = 'Hello' ].
	self assertEmpty: errors
]

{ #category : 'tests - limits' }
YServerTest >> testMoreConnectionsThanAllowed [
	"One more is refused, and the next one is served again when somebody has left."

	| sockets |
	server
		maximumConnections: 3;
		start.
	sockets := (1 to: 3) collect: [ :index | self webSocketFor: 'notes' ].
	3 timesRepeat: [ self should: [ self webSocketFor: 'notes' ] raise: NetworkError , ZnWebSocketFailed ].
	sockets first break.
	self waitUntil: [
			[
				sockets at: 1 put: (self webSocketFor: 'notes').
				true ]
				on: NetworkError , ZnWebSocketFailed
				do: [ false ] ].
	self should: [ self webSocketFor: 'notes' ] raise: NetworkError , ZnWebSocketFailed.
	sockets do: [ :each | each break ]
]

{ #category : 'tests - documents' }
YServerTest >> testNames [

	{ 'a b'. 'a/b'. 'Zoé'. '50%' } do: [ :each |
			(self textOf: (self clientFor: each)) add: each.
			self waitUntil: [ ((server documentNamed: each) getText: 'text') string = each ] ]
]

{ #category : 'tests - documents' }
YServerTest >> testNothingArrivesAfterRelease [
	"The process of the connection has a message already, and waits for the document. Then the client goes."

	| client document text |
	client := self clientFor: 'notes'.
	document := client document.
	text := self textOf: client.
	document critical: [
			((server documentNamed: 'notes') getText: 'text') add: 'late'.
			500 milliSeconds wait.
			client release ].
	200 milliSeconds wait.
	self assert: client status equals: #disconnected.
	self assertEmpty: text
]

{ #category : 'tests - limits' }
YServerTest >> testOnlyThisComputer [

	self assert: server address equals: #[ 127 0 0 1 ].
	self
		assert: (YServer new
				 port: 0;
				 address;
				 address)
		equals: #[ 127 0 0 1 ]
]

{ #category : 'tests - limits' }
YServerTest >> testOrigins [

	| headers |
	headers := self webSocketHeaders.
	headers at: 'Origin' put: 'https://example.org'.
	self assert: (self statusOf: headers at: '/notes') equals: 403.
	headers at: 'Origin' put: 'null'.
	self assert: (self statusOf: headers at: '/notes') equals: 403.
	headers at: 'Origin' put: 'http://localhost:5173'.
	self assert: (self statusOf: headers at: '/notes') equals: 101.
	server origins: #( 'https://example.org' ).
	self assert: (self statusOf: headers at: '/notes') equals: 403.
	headers at: 'Origin' put: 'https://example.org'.
	self assert: (self statusOf: headers at: '/notes') equals: 101
]

{ #category : 'tests - limits' }
YServerTest >> testPages [

	self assert: (self statusOf: Dictionary new at: '/') equals: 200.
	server pages: (ZnValueDelegate with: [ :request | ZnResponse notFound: request uri ]).
	self assert: (self statusOf: Dictionary new at: '/') equals: 404
]

{ #category : 'tests - limits' }
YServerTest >> testPlacesTakenByOtherCode [
	"The other end has its places before, so that only the server can make room. The table of the virtual machine gets twice as large then, and never smaller, so an image does not do this over and over."

	| socket taken |
	(Smalltalk vm maxExternalSemaphores ifNil: [ SmallInteger maxVal ]) > 10000 ifTrue: [ ^ self skip: 'The table is large already' ].
	socket := Socket newTCP.
	taken := OrderedCollection new.
	[
		self takePlacesIn: taken.
		socket connectTo: #[ 127 0 0 1 ] port: server port.
		socket waitForConnectionFor: 5.
		socket sendData: (String crlf join: #( 'GET / HTTP/1.1' 'Connection: close' '' '' )).
		self assert: ((socket receiveDataTimeout: 5) beginsWith: 'HTTP/1.1 200') ] ensure: [
			taken do: [ :each | Smalltalk unregisterExternalObject: each ].
			socket destroy ].
	self assertEmpty: errors
]

{ #category : 'tests - documents' }
YServerTest >> testPortInUse [

	| other |
	other := YServer on: server port.
	self should: [ other start ] raise: NetworkError.
	self deny: other isRunning.
	self assert: server isRunning
]

{ #category : 'tests - limits' }
YServerTest >> testRefusedClient [

	| client refusal |
	server accept: [ :request :name | (request uri queryAt: 'token' ifAbsent: [ nil ]) = 'yes' ].
	client := self unconnectedClientFor: 'notes'.
	client whenRefusedDo: [ :event | refusal := event ].
	client connect.
	self waitUntil: [ refusal isNotNil ].
	self assert: refusal code equals: 4403.
	self deny: client isConnected.
	client queryAt: 'token' put: 'yes'.
	client
		connect;
		waitUntilSynced
]

{ #category : 'tests - limits' }
YServerTest >> testRefusedConnectionsAreTold [
	"Once for all of them, as each comes again soon."

	| sockets |
	server
		maximumConnections: 1;
		start.
	sockets := { (self webSocketFor: 'notes') }.
	3 timesRepeat: [ self should: [ self webSocketFor: 'notes' ] raise: NetworkError , ZnWebSocketFailed ].
	server refresh.
	self assert: errors size equals: 1.
	self assert: (errors first messageText includesSubstring: '3').
	server refresh.
	self assert: errors size equals: 1.
	sockets do: [ :each | each break ]
]

{ #category : 'tests - several processes' }
YServerTest >> testServerInATransaction [
	"A program that holds a document asks the server for others, while a client waits for that document."

	| document client answers started process |
	document := server documentNamed: 'notes'.
	server documentNamed: 'old'.
	started := Semaphore new.
	process := [
		           document transact: [
				           started signal.
				           300 milliSeconds wait.
				           (document getText: 'text') add: 'Hello'.
				           ((server documentNamed: 'log') getArray: 'log') add: 'changed'.
				           server release: 'old'.
				           answers := {
					                      (server awarenessNamed: 'log') states size.
					                      server names } ] ] fork.
	started wait.
	client := self unconnectedClientFor: 'notes'.
	client connect.
	self waitUntil: [ answers isNotNil ].
	client waitUntilSynced.
	self assert: answers equals: {
			0.
			#( 'log' 'notes' ) }.
	self assert: (self textOf: client) string equals: 'Hello'
]

{ #category : 'tests - several processes' }
YServerTest >> testServerInAnObserver [
	"An observer asks the server for another document, while a client goes that has this one."

	| document client isAsking |
	document := server documentNamed: 'notes'.
	client := self clientFor: 'notes'.
	isAsking := false.
	document
		whenUpdatedDo: [ :event |
				isAsking := true.
				300 milliSeconds wait.
				((server documentNamed: 'log') getArray: 'log') add: 'changed'.
				isAsking := false ]
		for: self.
	[ (document getText: 'text') add: 'Hello' ] fork.
	self waitUntil: [ isAsking ].
	client breakConnection.
	self waitUntil: [ isAsking not ].
	self assert: ((server documentNamed: 'log') getArray: 'log') asArray equals: #( 'changed' ).
	self assert: server names equals: #( 'log' 'notes' )
]

{ #category : 'tests - documents' }
YServerTest >> testServerThatStartsAgain [

	| client port |
	client := self clientFor: 'notes'.
	(self textOf: client) add: 'Hello'.
	port := server port.
	server stop.
	self waitUntil: [ client isConnected not ].
	server := YServer on: port.
	server start.
	self waitUntil: [ client isSynced ].
	self waitUntil: [ ((server documentNamed: 'notes') getText: 'text') string = 'Hello' ]
]

{ #category : 'tests - limits' }
YServerTest >> testSilentConnectionGivesItsPlace [
	"The computer of a client sleeps, and the client comes again before the server gives up the old connection."

	| sockets silent |
	server
		maximumConnections: 2;
		start.
	sockets := OrderedCollection new.
	sockets add: (self webSocketFor: 'notes').
	self waitUntil: [ (self roomNamed: 'notes') connections size = 1 ].
	silent := (self roomNamed: 'notes') connections first.
	sockets add: (self webSocketFor: 'notes').
	self waitUntil: [ (self roomNamed: 'notes') connections size = 2 ].
	(silent instVarNamed: #webSocket) askWhetherAlive.
	self should: [ self webSocketFor: 'notes' ] raise: NetworkError , ZnWebSocketFailed.
	(server patienceWithSilence + 100) milliSeconds wait.
	sockets add: (self webSocketFor: 'notes').
	self waitUntil: [ (self roomNamed: 'notes') connections size = 2 ].
	self deny: ((self roomNamed: 'notes') connections includes: silent).
	self should: [ self webSocketFor: 'notes' ] raise: NetworkError , ZnWebSocketFailed.
	sockets do: [ :each | each break ]
]

{ #category : 'tests - limits' }
YServerTest >> testSlowClientIsSentAway [
	"Who does not read is not waited for."

	| here socket |
	server maximumMessageSize: 100000.
	here := self clientFor: 'notes'.
	socket := YWebSocket to: server url , '/notes'.
	self waitUntil: [ (server instVarNamed: #rooms) values first connections size = 2 ].
	200 timesRepeat: [
			(self textOf: here) add: (String new: 50000 withAll: $a).
			(self textOf: here) removeFrom: 1 to: 50000 ].
	self waitUntil: [ (server instVarNamed: #rooms) values first connections size = 1 ].
	self assert: here isConnected.
	socket break
]

{ #category : 'tests - limits' }
YServerTest >> testSocketThatListensIsLost [
	"The virtual machine closes it when the system has no file for the next connection. Those who are connected stay, and others can come again."

	| client port |
	client := self clientFor: 'notes'.
	port := server port.
	(server instVarNamed: #httpServer) serverSocket destroy.
	self waitUntil: [
			[ (self statusOf: Dictionary new at: '/') = 200 ]
				on: NetworkError
				do: [ false ] ].
	self assert: server port equals: port.
	self assert: client isConnected
]

{ #category : 'tests - awareness' }
YServerTest >> testStateGoesWithTheLastConnection [
	"A client that connects again may be there before the server knows that the first connection is over."

	| state room first second |
	server documentNamed: 'notes'.
	room := self roomNamed: 'notes'.
	state := YAwareness on: (YDocument new
			          clientId: 5;
			          yourself).
	first := room addConnectionOn: (YConnectionInMemory webSocketOn: #[  ]).
	second := room addConnectionOn: (YConnectionInMemory webSocketOn: #[  ]).
	{
		first.
		second } do: [ :each |
			state renew.
			room awareness applyUpdate: state asUpdate origin: each.
			self assert: each clients asArray equals: #( 5 ) ].
	self assertEmpty: first clients.
	room removeConnection: first.
	self assert: (room awareness stateOf: 5) isNotNil.
	room removeConnection: second.
	self assert: (room awareness stateOf: 5) isNil
]

{ #category : 'tests - several processes' }
YServerTest >> testStopInATransaction [
	"One client is there already, and one waits for the document."

	| document early late isStopped |
	document := server documentNamed: 'notes'.
	early := self clientFor: 'notes'.
	late := self unconnectedClientFor: 'notes'.
	isStopped := false.
	[
		document transact: [
				(document getText: 'text') add: 'Hello'.
				late connect.
				self waitUntil: [ late isConnected ].
				server stop ].
		isStopped := true ] fork.
	self waitUntil: [ isStopped ].
	self assertEmpty: server names.
	self waitUntil: [ (early isConnected or: [ late isConnected ]) not ]
]

{ #category : 'tests - limits' }
YServerTest >> testStopWithoutASocket [
	"The port is taken by somebody else when the server wants it back. A server that is stopped then does not take it later."

	| port listener other |
	port := server port.
	listener := server instVarNamed: #httpServer.
	listener serverSocket destroy.
	other := ZnNetworkingUtils serverSocketOn: port interface: YServer thisComputer.
	[ self waitUntil: [ listener serverSocket isNil ] ] ensure: [
			server stop.
			other destroy ].
	1 second wait.
	(ZnNetworkingUtils serverSocketOn: port interface: YServer thisComputer) destroy
]

{ #category : 'tests - documents' }
YServerTest >> testTextsOfEachLength [
	"The messages have all the sizes around 126 and 127, which mean something else in a WebSocket."

	| here there written |
	here := self clientFor: 'notes'.
	there := self clientFor: 'notes'.
	written := 0.
	90 to: 130 do: [ :length |
			(self textOf: here) add: (String new: length withAll: $a).
			written := written + length.
			self waitUntil: [ (self textOf: there) size = written ] ].
	self assertEmpty: errors
]

{ #category : 'tests - limits' }
YServerTest >> testTooLargeDocument [

	| client refusal |
	server maximumDocumentSize: 1000.
	client := self clientFor: 'notes'.
	client whenRefusedDo: [ :event | refusal := event ].
	50 timesRepeat: [
			(self textOf: client) add: (String new: 100 withAll: $a).
			(self textOf: client) removeFrom: 1 to: 100 ].
	(self textOf: client) add: 'b'.
	self waitUntil: [ ((server documentNamed: 'notes') getText: 'text') string = 'b' ].
	self assert: refusal isNil.
	(self textOf: client) add: (String new: 900 withAll: $a).
	(self textOf: client) add: (String new: 900 withAll: $a).
	self waitUntil: [ refusal isNotNil ].
	self assert: refusal code equals: 4413.
	self assert: (server documentNamed: 'notes') asUpdate size < 1000
]

{ #category : 'tests - limits' }
YServerTest >> testTooLargeMessage [

	| client refusal |
	server maximumMessageSize: 1000.
	client := self clientFor: 'notes'.
	client whenRefusedDo: [ :event | refusal := event ].
	(self textOf: client) add: (String new: 2000 withAll: $a).
	self waitUntil: [ refusal isNotNil ].
	self assert: refusal code equals: 4413.
	self assertEmpty: (server documentNamed: 'notes') stateVector
]

{ #category : 'tests - documents' }
YServerTest >> testTwoClients [

	| here there |
	here := self clientFor: 'notes'.
	there := self clientFor: 'notes'.
	(self textOf: here) add: 'Hello'.
	self waitUntil: [ (self textOf: there) string = 'Hello' ].
	(self textOf: there) removeFrom: 2 to: 5.
	self waitUntil: [ (self textOf: here) string = 'H' ]
]

{ #category : 'tests - limits' }
YServerTest >> testUndoneContentCounts [
	"What an undo made is never joined with its neighbour, so the document takes more bytes than another one with the same content."

	| map manager client document refusal text |
	server maximumDocumentSize: 1500.
	document := server documentNamed: 'notes'.
	map := document getMap: 'map'.
	manager := YUndoManager on: map.
	manager captureTimeout: 0.
	manager trackedOrigins add: YServerConnection.
	50 timesRepeat: [
			map
				at: 'k' put: 'aaaa';
				removeKey: 'k'.
			manager undo ].
	self assert: document asUpdate size < 1500.
	client := self unconnectedClientFor: 'notes'.
	client whenRefusedDo: [ :event | refusal := event ].
	client
		connect;
		waitUntilSynced.
	text := self textOf: client.
	1 to: 60 do: [ :index |
			refusal ifNil: [
					text add: (String new: 100 withAll: $a).
					self waitUntil: [ refusal isNotNil or: [ (document getText: 'text') size = (index * 100) ] ].
					self assert: document asUpdate size <= 1500 ] ].
	self assert: refusal isNotNil
]

{ #category : 'tests - documents' }
YServerTest >> testWaitingChangeReachesTheClientThatEndsTheWait [
	"The server has an update that waits for another one. Whoever sends that one does not know the first."

	| updates source early late |
	updates := OrderedCollection new.
	source := YDocument new.
	source whenUpdatedDo: [ :event | updates add: event update ].
	(source getText: 'text')
		add: 'a';
		add: 'b';
		removeAt: 1.
	#( 2 3 ) do: [ :index |
			| name |
			name := index printString.
			late := self clientFor: name.
			early := self unconnectedClientFor: name.
			early document applyUpdate: (updates at: index).
			early
				connect;
				waitUntilSynced.
			self waitUntil: [ (self roomNamed: name) document isWaiting ].
			late document applyUpdate: updates first.
			self waitUntil: [ (self roomNamed: name) document isWaiting not ].
			self waitUntil: [ (YSnapshot of: late document) = (YSnapshot of: (self roomNamed: name) document) ].
			self assert: (YSnapshot of: early document) equals: (YSnapshot of: late document) ]
]

{ #category : 'tests - documents' }
YServerTest >> testWaitingChangeReachesTheServer [
	"The same the other way round: the client has an update that waits, and the server sends the one that ends the wait."

	| updates source client |
	updates := OrderedCollection new.
	source := YDocument new.
	source whenUpdatedDo: [ :event | updates add: event update ].
	(source getText: 'text')
		add: 'a';
		add: 'b'.
	client := self clientFor: 'notes'.
	client document applyUpdate: updates second.
	(server documentNamed: 'notes') applyUpdate: updates first.
	self waitUntil: [ (self textOf: client) string = 'ab' ].
	self waitUntil: [ ((server documentNamed: 'notes') getText: 'text') string = 'ab' ]
]

{ #category : 'running' }
YServerTest >> textOf: aClient [

	^ aClient document getText: 'text'
]

{ #category : 'running' }
YServerTest >> unconnectedClientFor: aString [

	^ clients add: (YClient document: YDocument new url: server url name: aString)
]

{ #category : 'running' }
YServerTest >> waitUntil: aBlock [

	| deadline |
	deadline := DateAndTime now + 10 seconds.
	[ aBlock value ] whileFalse: [
			DateAndTime now > deadline ifTrue: [ self fail: 'It did not happen in time' ].
			5 milliSeconds wait ]
]

{ #category : 'tests - limits' }
YServerTest >> webSocketFor: aString [

	^ YWebSocket to: (server url asZnUrl addPathSegment: aString) printString
]

{ #category : 'running' }
YServerTest >> webSocketHeaders [

	^ {
		  ('Upgrade' -> 'websocket').
		  ('Connection' -> 'Upgrade').
		  ('Sec-WebSocket-Version' -> '13').
		  ('Sec-WebSocket-Key' -> 'dGhlIHNhbXBsZSBub25jZQ==') } asDictionary
]
