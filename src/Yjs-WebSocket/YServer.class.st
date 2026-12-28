"
I let several programs edit the same documents, in Pharo with a YClient and in browsers or Node with y-websocket. The path of the address is the name of the document: `ws://localhost:1234/notes` is for the document `notes`.

```smalltalk
| server client document |
server := YServer new.
server port: 0; start.
document := YDocument new.
client := YClient document: document url: server url name: 'notes'.
client connect; waitUntilSynced.
((server documentNamed: 'notes') getText: 'text') add: 'Hello'.
[ (document getText: 'text') isEmpty ] whileTrue: [ 10 milliSeconds wait ].
client disconnect.
server stop.
(document getText: 'text') string. ""'Hello'""
```

- `folder` is where the documents are kept, a YDocumentFolder. Without one they are only in the image.
- Only this computer can connect, until `address` says otherwise, and a web page only when it comes from this computer, until `origins` says otherwise.
- `accept:` decides who may have which document.
- `maximumMessageSize` and `maximumDocumentSize` are in bytes. The second one is for the document after the change, as `asUpdate` writes it. Who goes beyond is sent away with the code 4413.
- `maximumConnections` is how many may be connected at the same time. One more is refused, and served again when somebody has left.
- `pages` answers requests that are no WebSocket.

A program may ask me for a document while it holds another one, in a transaction or an observer. So whoever holds my `mutex` never waits for a document: the document comes first, then the mutex.
"
Class {
	#name : 'YServer',
	#superclass : 'Object',
	#instVars : [
		'port',
		'address',
		'folder',
		'maximumMessageSize',
		'maximumDocumentSize',
		'acceptBlock',
		'origins',
		'pages',
		'errorBlock',
		'rooms',
		'mutex',
		'httpServer',
		'ticker',
		'maximumConnections',
		'webSockets'
	],
	#category : 'Yjs-WebSocket-Server',
	#package : 'Yjs-WebSocket',
	#tag : 'Server'
}

{ #category : 'constants' }
YServer class >> defaultPort [

	^ 1234
]

{ #category : 'instance creation' }
YServer class >> on: anInteger [
	"Answer a server for this port, which start begins. Port 0 lets the system choose one."

	^ self new
		  port: anInteger;
		  yourself
]

{ #category : 'constants' }
YServer class >> thisComputer [
	"Answer the address under which only programs of this computer find a server."

	^ #[ 127 0 0 1 ]
]

{ #category : 'accessing' }
YServer >> accept: aBlock [
	"aBlock gets the ZnRequest and the name of the document, and answers whether this client may have it."

	acceptBlock := aBlock
]

{ #category : 'accessing' }
YServer >> address [

	^ address
]

{ #category : 'accessing' }
YServer >> address: aByteArray [
	"Listen at another address than that of this computer alone. With nil everybody can connect who reaches this computer: decide then with accept: who may."

	address := aByteArray
]

{ #category : 'documents' }
YServer >> awarenessNamed: aString [
	"Answer who is at a document."

	^ (self keepRoomNamed: aString) awareness
]

{ #category : 'private' }
YServer >> checkPort [
	"The process of Zinc that listens has nobody to handle its error, which ends an image without a window. So try the port here first."

	[
		(address
			 ifNil: [ ZnNetworkingUtils serverSocketOn: port ]
			 ifNotNil: [ ZnNetworkingUtils serverSocketOn: port interface: address ]) destroy ]
		on: Error
		do: [ NetworkError signal: 'The port cannot be used' ]
]

{ #category : 'private' }
YServer >> closeIfUnused: aRoom [
	"A document that is in a folder leaves the image when nobody needs it. Without a folder only an empty one does."

	aRoom document critical: [
		mutex critical: [ (aRoom isUsed not and: [ folder isNotNil or: [ aRoom isEmpty ] ]) ifTrue: [ self closeRoom: aRoom ] ] ]
]

{ #category : 'private' }
YServer >> closeRoom: aRoom [
	"Send this only while no other process may use the document or my rooms. Another room may have the name since I was stopped."

	(rooms at: aRoom name ifAbsent: [ nil ]) == aRoom ifFalse: [ ^ self ].
	aRoom leave.
	rooms removeKey: aRoom name.
	folder ifNotNil: [ folder close: aRoom name ]
]

{ #category : 'documents' }
YServer >> documentNamed: aString [
	"Answer the document that the clients of this name share, to read or change it here. It stays in the image until release: gives it back."

	^ (self keepRoomNamed: aString) document
]

{ #category : 'accessing' }
YServer >> folder [

	^ folder
]

{ #category : 'accessing' }
YServer >> folder: aFileReference [
	"Keep the documents there."

	folder := YDocumentFolder on: aFileReference
]

{ #category : 'initialization' }
YServer >> initialize [

	super initialize.
	port := self class defaultPort.
	address := self class thisComputer.
	maximumConnections := 1024.
	maximumMessageSize := 16 * 1024 * 1024.
	maximumDocumentSize := 64 * 1024 * 1024.
	acceptBlock := [ :request :name | true ].
	errorBlock := [ :error | error traceCr ].
	pages := ZnValueDelegate with: [ :request | ZnResponse ok: (ZnEntity text: 'This is a server for the documents of Yjs.') ].
	rooms := Dictionary new.
	webSockets := IdentitySet new.
	mutex := Mutex new
]

{ #category : 'serving' }
YServer >> isOriginAllowed: aRequest [
	"A page of any site could connect to a server on the computer of whoever looks at it."

	| origin host |
	origin := aRequest headers at: 'Origin' ifAbsent: [ ^ true ].
	origins ifNotNil: [ ^ origins includes: origin ].
	host := [ origin asZnUrl host ]
		        on: Error
		        do: [ ^ false ].
	^ #( 'localhost' '127.0.0.1' '[::1]' ) includes: host
]

{ #category : 'running' }
YServer >> isRunning [

	^ httpServer isNotNil and: [ httpServer isRunning ]
]

{ #category : 'private' }
YServer >> keepRoomNamed: aString [

	^ (mutex critical: [ (self roomNamed: aString) keep ]) getReady
]

{ #category : 'accessing' }
YServer >> maximumConnections [
	"Answer how many may be connected at the same time."

	^ maximumConnections
]

{ #category : 'accessing' }
YServer >> maximumConnections: anInteger [
	"One more is sent away, and may come again when somebody has left. This counts from the next `start` on. The system has a limit of its own for open files."

	maximumConnections := anInteger
]

{ #category : 'accessing' }
YServer >> maximumDocumentSize [

	^ maximumDocumentSize
]

{ #category : 'accessing' }
YServer >> maximumDocumentSize: anInteger [

	maximumDocumentSize := anInteger
]

{ #category : 'accessing' }
YServer >> maximumMessageSize [

	^ maximumMessageSize
]

{ #category : 'accessing' }
YServer >> maximumMessageSize: anInteger [

	maximumMessageSize := anInteger
]

{ #category : 'documents' }
YServer >> names [
	"Answer the names of the documents that are in use."

	^ mutex critical: [ rooms keys sorted ]
]

{ #category : 'serving' }
YServer >> note: anError [
	"The one who hears of it may fail too, but not end the process that serves the others."

	[ errorBlock value: anError ]
		on: Error
		do: [ :error | error traceCr ]
]

{ #category : 'accessing' }
YServer >> origins: aCollection [
	"Pages of these sites may connect, such as 'https://example.org'. A browser says where a page is from. Other programs do not, and accept: is for them."

	origins := aCollection
]

{ #category : 'accessing' }
YServer >> pageUrl [
	"Answer the address of my pages in a browser."

	^ (self url copyReplaceAll: 'ws://' with: 'http://') , '/'
]

{ #category : 'accessing' }
YServer >> pages [

	^ pages
]

{ #category : 'accessing' }
YServer >> pages: aDelegate [
	"A delegate of Zinc answers requests that are no WebSocket, such as one for the page that has the editor."

	pages := aDelegate
]

{ #category : 'constants' }
YServer >> patienceWithSilence [
	"Answer how many milliseconds a connection has to say that it is still there, before it may lose its place to another one."

	^ 2000
]

{ #category : 'accessing' }
YServer >> port [
	"Answer the port at which I listen."

	^ httpServer ifNil: [ port ] ifNotNil: [ httpServer port ]
]

{ #category : 'accessing' }
YServer >> port: anInteger [

	port := anInteger
]

{ #category : 'private' }
YServer >> refresh [
	"Who says nothing any more is gone."

	self roomsDo: [ :each | each refresh ].
	httpServer ifNotNil: [ :listener | listener noteRefused ]
]

{ #category : 'documents' }
YServer >> release: aString [
	"I need this document no more. It leaves the image when nobody is connected to it."

	| room |
	room := mutex critical: [ (rooms at: aString ifAbsent: [ ^ self ]) dismiss ].
	self closeIfUnused: room
]

{ #category : 'private' }
YServer >> roomNamed: aString [

	^ rooms
		  at: aString
		  ifAbsentPut: [
		  YServerRoom server: self name: aString document: (folder ifNil: [ YDocument new ] ifNotNil: [ folder open: aString ]) ]
]

{ #category : 'private' }
YServer >> roomsDo: aBlock [

	(mutex critical: [ rooms values ]) do: aBlock
]

{ #category : 'serving' }
YServer >> serve: aRequest on: aWebSocket [
	"Talk with one client until it goes. This runs in a process of the connection."

	mutex critical: [ webSockets add: aWebSocket ].
	[ self serveAllowed: aRequest on: aWebSocket ] ensure: [ mutex critical: [ webSockets remove: aWebSocket ifAbsent: [ ] ] ]
]

{ #category : 'serving' }
YServer >> serveAllowed: aRequest on: aWebSocket [
	"Send the client away when it may not have the document."

	| name |
	aWebSocket maximumMessageSize: maximumMessageSize.
	name := aRequest uri path ifNil: [ '' ].
	[
		(acceptBlock value: aRequest value: name)
			ifTrue: [ self serveRoomNamed: name on: aWebSocket ]
			ifFalse: [ aWebSocket refuseWith: 4403 reason: 'You may not have this document' ] ]
		on: Error
		do: [ :error |
				self note: error.
				aWebSocket refuseWith: 1011 reason: 'The server failed' ]
]

{ #category : 'serving' }
YServer >> serveRoomNamed: aString on: aWebSocket [

	| room |
	room := mutex critical: [ (self roomNamed: aString) enter ].
	[
		room
			getReady;
			serve: aWebSocket ] ensure: [
			mutex critical: [ room exit ].
			self closeIfUnused: room ]
]

{ #category : 'private' }
YServer >> silentWebSocket [
	"Answer the connection that has not said for the longest time that it is still there, or nil when all have."

	^ mutex critical: [
			  | silent |
			  silent := webSockets select: [ :each | each silence > self patienceWithSilence ].
			  silent ifEmpty: [ nil ] ifNotEmpty: [ silent detectMax: [ :each | each silence ] ] ]
]

{ #category : 'running' }
YServer >> start [

	self stop.
	self checkPort.
	YSocket makeRoomFor: maximumConnections + 2.
	httpServer := YServerListener server: self port: port.
	httpServer
		bindingAddress: address;
		maximumNumberOfConcurrentConnections: maximumConnections;
		delegate: (YServerDelegate server: self);
		start.
	self waitUntilListening.
	ticker := [
		          [
			          3 seconds wait.
			          self refresh ] repeat ] forkAt: Processor userSchedulingPriority named: 'Yjs server'
]

{ #category : 'running' }
YServer >> stop [
	"Send everybody away and end the writing of the documents."

	httpServer ifNil: [ ^ self ].
	ticker ifNotNil: [ ticker terminate ].
	ticker := nil.
	self roomsDo: [ :each | each closeConnections ].
	httpServer stop.
	httpServer := nil.
	self roomsDo: [ :each | each document critical: [ mutex critical: [ self closeRoom: each ] ] ]
]

{ #category : 'accessing' }
YServer >> url [
	"Answer what a client on this computer connects to."

	^ 'ws://localhost:' , self port printString
]

{ #category : 'private' }
YServer >> waitUntilListening [

	| deadline |
	deadline := DateAndTime now + 5 seconds.
	[ httpServer isListening ] whileFalse: [
			DateAndTime now > deadline ifTrue: [
					self stop.
					NetworkError signal: 'The port cannot be used' ].
			10 milliSeconds wait ]
]

{ #category : 'accessing' }
YServer >> whenErrorDo: aBlock [
	"Evaluate aBlock with an error that a client made or met. The others are not disturbed by it."

	errorBlock := aBlock
]
