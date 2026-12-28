"
I accept the connections of a YServer, and go on whatever happens to one of them.

The server of Zinc ends for good when a connection cannot be accepted, because its process has nobody to handle the error. This happens when the virtual machine has no place left for the semaphores of a socket, or when the system allows no more open files. I tell the error to the server, wait a moment and go on. When the system took my socket away, I open a new one at the same port.

I am made and started by a YServer:

```smalltalk
| server |
server := YServer new.
server port: 0; maximumConnections: 2000; start.
server isRunning. ""true""
server stop
```
"
Class {
	#name : 'YServerListener',
	#superclass : 'ZnManagingMultiThreadedServer',
	#instVars : [
		'server'
	],
	#category : 'Yjs-WebSocket-Server',
	#package : 'Yjs-WebSocket',
	#tag : 'Server'
}

{ #category : 'instance creation' }
YServerListener class >> server: aServer port: anInteger [

	^ (self on: anInteger)
		  setServer: aServer;
		  yourself
]

{ #category : 'private' }
YServerListener >> initializeServerSocket [
	"When a server comes back, all its clients come at the same moment. The system lets them wait in a queue, which has only 32 places in Zinc. The system may give fewer places than I ask for."

	| socket |
	socket := Socket newTCP.
	[
		ZnNetworkingUtils default setServerSocketOptions: socket.
		socket
			listenOn: self port
			backlogSize: (server maximumConnections max: 128)
			interface: (self bindingAddress ifNil: [ #[ 0 0 0 0 ] ]).
		socket isValid ifFalse: [ NetworkError signal: 'The port cannot be used' ] ] ifCurtailed: [ socket destroy ].
	serverSocket := socket.
	self port isZero ifTrue: [ self optionAt: #port put: socket port ].
	self logServerSocketBound
]

{ #category : 'testing' }
YServerListener >> isRunning [
	"I also run while I have no socket and try to get one again. Whoever stops me then must end that."

	^ process isNotNil
]

{ #category : 'server' }
YServerListener >> listen [
	"The virtual machine closes the socket that listens when the system has no file for the next connection."

	(serverSocket isNotNil and: [ serverSocket isValid ]) ifTrue: [ ^ self ].
	self
		releaseServerSocket;
		initializeServerSocket
]

{ #category : 'server' }
YServerListener >> listenLoop [
	"Serve one connection after the other until I am stopped. An error here is about one connection, or about what the system allows at this moment. It is no reason to end."

	[
		[
			[ self serveNext ]
				on: Error
				do: [ :error |
						server note: error.
						self retryDelay wait ] ] repeat ] ifCurtailed: [ self releaseServerSocket ]
]

{ #category : 'private' }
YServerListener >> rejectConnection: aSocketStream [
	"Say that there are too many. The other end may be gone already, or not read it."

	[ super rejectConnection: aSocketStream ]
		on: NetworkError , PrimitiveFailed
		do: [ :error |
				aSocketStream destroy.
				ZnTooManyConcurrentConnections signal ]
]

{ #category : 'constants' }
YServerListener >> retryDelay [
	"Answer how long I wait after an error."

	^ 500 milliSeconds
]

{ #category : 'server' }
YServerListener >> serveNext [
	"Other code may take places in the virtual machine while I wait, so look for room when somebody is there."

	self listen.
	serverSocket
		waitForConnectionFor: self acceptWaitTimeout
		ifClosed: [ NetworkError signal: 'The system closed the socket that listens. Maybe it allows no more open files' ]
		ifTimedOut: [ ^ self noteAcceptWaitTimedOut ].
	YSocket makeRoomFor: 2.
	self serveConnectionsOn: serverSocket
]

{ #category : 'initialization' }
YServerListener >> setServer: aServer [

	server := aServer
]
